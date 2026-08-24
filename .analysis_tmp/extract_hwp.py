"""Minimal read-only HWP 5.x text extractor for analysis.

The input used by this project has an .hwpx suffix but is an OLE/CFBF HWP 5
document.  This script reads the compound-file streams, inflates BodyText
sections, and emits paragraph text without changing the source document.
"""

from __future__ import annotations

import argparse
import json
import struct
import zlib
from dataclasses import dataclass
from pathlib import Path


FREE = 0xFFFFFFFF
END = 0xFFFFFFFE


@dataclass
class DirectoryEntry:
    name: str
    object_type: int
    start_sector: int
    size: int
    entry_id: int


class CompoundFile:
    def __init__(self, path: Path) -> None:
        self.data = path.read_bytes()
        if self.data[:8] != bytes.fromhex("D0CF11E0A1B11AE1"):
            raise ValueError("not an OLE/CFBF compound document")

        self.major = struct.unpack_from("<H", self.data, 26)[0]
        self.sector_size = 1 << struct.unpack_from("<H", self.data, 30)[0]
        self.mini_sector_size = 1 << struct.unpack_from("<H", self.data, 32)[0]
        self.num_fat_sectors = struct.unpack_from("<I", self.data, 44)[0]
        self.first_dir_sector = struct.unpack_from("<I", self.data, 48)[0]
        self.mini_cutoff = struct.unpack_from("<I", self.data, 56)[0]
        self.first_mini_fat_sector = struct.unpack_from("<I", self.data, 60)[0]
        self.num_mini_fat_sectors = struct.unpack_from("<I", self.data, 64)[0]
        self.first_difat_sector = struct.unpack_from("<I", self.data, 68)[0]
        self.num_difat_sectors = struct.unpack_from("<I", self.data, 72)[0]

        difat = list(struct.unpack_from("<109I", self.data, 76))
        difat = [sid for sid in difat if sid not in (FREE, END)]
        next_difat = self.first_difat_sector
        for _ in range(self.num_difat_sectors):
            sector = self._sector(next_difat)
            count = self.sector_size // 4 - 1
            values = struct.unpack_from(f"<{count + 1}I", sector, 0)
            difat.extend(sid for sid in values[:-1] if sid not in (FREE, END))
            next_difat = values[-1]
            if next_difat == END:
                break

        fat_values: list[int] = []
        for sid in difat[: self.num_fat_sectors]:
            sector = self._sector(sid)
            fat_values.extend(struct.unpack_from(f"<{self.sector_size // 4}I", sector, 0))
        self.fat = fat_values

        directory_bytes = self._read_fat_stream(self.first_dir_sector)
        self.entries: list[DirectoryEntry] = []
        for offset in range(0, len(directory_bytes) - 127, 128):
            record = directory_bytes[offset : offset + 128]
            name_bytes = struct.unpack_from("<H", record, 64)[0]
            if name_bytes >= 2:
                name = record[: name_bytes - 2].decode("utf-16le", errors="replace")
            else:
                name = ""
            object_type = record[66]
            start_sector = struct.unpack_from("<I", record, 116)[0]
            size = struct.unpack_from("<Q", record, 120)[0]
            if self.major == 3:
                size &= 0xFFFFFFFF
            self.entries.append(
                DirectoryEntry(name, object_type, start_sector, size, offset // 128)
            )

        roots = [entry for entry in self.entries if entry.object_type == 5]
        if not roots:
            raise ValueError("compound document has no root storage")
        self.root = roots[0]
        self.mini_stream = self._read_fat_stream(self.root.start_sector, self.root.size)

        mini_fat_bytes = b""
        if self.num_mini_fat_sectors and self.first_mini_fat_sector not in (FREE, END):
            mini_fat_bytes = self._read_fat_stream(
                self.first_mini_fat_sector,
                self.num_mini_fat_sectors * self.sector_size,
            )
        self.mini_fat = list(
            struct.unpack_from(f"<{len(mini_fat_bytes) // 4}I", mini_fat_bytes, 0)
        ) if mini_fat_bytes else []

    def _sector(self, sector_id: int) -> bytes:
        if sector_id in (FREE, END) or sector_id < 0:
            raise ValueError(f"invalid sector id {sector_id:#x}")
        offset = (sector_id + 1) * self.sector_size
        return self.data[offset : offset + self.sector_size]

    @staticmethod
    def _chain(start: int, allocation: list[int]) -> list[int]:
        chain: list[int] = []
        current = start
        seen: set[int] = set()
        while current not in (FREE, END):
            if current >= len(allocation) or current in seen:
                raise ValueError(f"broken allocation chain at {current:#x}")
            seen.add(current)
            chain.append(current)
            current = allocation[current]
        return chain

    def _read_fat_stream(self, start: int, size: int | None = None) -> bytes:
        if start in (FREE, END):
            return b""
        content = b"".join(self._sector(sid) for sid in self._chain(start, self.fat))
        return content if size is None else content[:size]

    def _read_mini_stream(self, start: int, size: int) -> bytes:
        chunks = []
        for sid in self._chain(start, self.mini_fat):
            offset = sid * self.mini_sector_size
            chunks.append(self.mini_stream[offset : offset + self.mini_sector_size])
        return b"".join(chunks)[:size]

    def stream(self, name: str) -> bytes:
        matches = [entry for entry in self.entries if entry.object_type == 2 and entry.name == name]
        if len(matches) != 1:
            raise KeyError(f"expected one stream named {name!r}, found {len(matches)}")
        entry = matches[0]
        if entry.size < self.mini_cutoff:
            return self._read_mini_stream(entry.start_sector, entry.size)
        return self._read_fat_stream(entry.start_sector, entry.size)

    def section_streams(self) -> list[DirectoryEntry]:
        sections = [
            entry
            for entry in self.entries
            if entry.object_type == 2 and entry.name.lower().startswith("section")
        ]
        return sorted(
            sections,
            key=lambda entry: int(entry.name[7:]) if entry.name[7:].isdigit() else entry.entry_id,
        )

    def read_entry(self, entry: DirectoryEntry) -> bytes:
        if entry.size < self.mini_cutoff:
            return self._read_mini_stream(entry.start_sector, entry.size)
        return self._read_fat_stream(entry.start_sector, entry.size)


def clean_para_text(payload: bytes) -> str:
    if len(payload) % 2:
        payload = payload[:-1]
    units = list(struct.unpack(f"<{len(payload) // 2}H", payload)) if payload else []
    output: list[str] = []
    i = 0
    extended_controls = set(range(1, 9)) | {11, 12} | set(range(14, 24))
    while i < len(units):
        code = units[i]
        if code in extended_controls:
            i += 8
            output.append(" ")
            continue
        if code == 9:
            output.append("\t")
        elif code in (10, 13):
            output.append("\n")
        elif code == 30:
            output.append("-")
        elif code == 31:
            output.append(" ")
        elif code >= 32:
            output.append(chr(code))
        i += 1
    text = "".join(output)
    return " ".join(text.replace("\u0000", " ").split())


def extract(path: Path) -> dict[str, object]:
    compound = CompoundFile(path)
    file_header = compound.stream("FileHeader")
    flags = struct.unpack_from("<I", file_header, 36)[0] if len(file_header) >= 40 else 0
    compressed = bool(flags & 0x1)
    sections: list[dict[str, object]] = []
    all_paragraphs: list[str] = []

    for entry in compound.section_streams():
        raw = compound.read_entry(entry)
        body = zlib.decompress(raw, -15) if compressed else raw
        paragraphs: list[str] = []
        offset = 0
        while offset + 4 <= len(body):
            header = struct.unpack_from("<I", body, offset)[0]
            offset += 4
            tag_id = header & 0x3FF
            size = (header >> 20) & 0xFFF
            if size == 0xFFF:
                if offset + 4 > len(body):
                    break
                size = struct.unpack_from("<I", body, offset)[0]
                offset += 4
            if offset + size > len(body):
                break
            payload = body[offset : offset + size]
            offset += size
            if tag_id == 67:  # HWPTAG_PARA_TEXT
                text = clean_para_text(payload)
                if text:
                    paragraphs.append(text)
                    all_paragraphs.append(text)
        sections.append({"name": entry.name, "paragraphs": paragraphs})

    return {
        "source": str(path),
        "format": "HWP 5.x OLE/CFBF",
        "compressed": compressed,
        "sections": sections,
        "paragraph_count": len(all_paragraphs),
        "text": "\n".join(all_paragraphs),
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=Path)
    parser.add_argument("--json", type=Path)
    parser.add_argument("--text", type=Path)
    args = parser.parse_args()
    result = extract(args.input)
    if args.json:
        args.json.write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding="utf-8")
    if args.text:
        args.text.write_text(str(result["text"]), encoding="utf-8")
    if not args.json and not args.text:
        print(result["text"])


if __name__ == "__main__":
    main()
