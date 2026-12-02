import fs from 'node:fs';

// 把两个 thin Mach-O 合成 fat（arm64 + arm64e），对齐 0x4000。
// 用法: node make-fat.mjs <输出> <thin1> <thin2>

const [out, ...inputs] = process.argv.slice(2);
if (!out || inputs.length === 0) {
  console.error('用法: node make-fat.mjs <输出> <thin...>');
  process.exit(2);
}

const ALIGN = 0x4000;
const thins = inputs.map(p => {
  const data = fs.readFileSync(p);
  const magic = data.readUInt32LE(0);
  if (magic !== 0xfeedfacf) throw new Error(`${p} 不是 64 位 Mach-O`);
  return {
    data,
    cputype: data.readUInt32LE(4),
    cpusubtype: data.readUInt32LE(8),
  };
});

const headerSize = 8 + thins.length * 20;
let offset = Math.ceil(headerSize / ALIGN) * ALIGN;

const header = Buffer.alloc(headerSize);
header.writeUInt32BE(0xcafebabe, 0);
header.writeUInt32BE(thins.length, 4);

const parts = [header];
let cursor = headerSize;
thins.forEach((t, i) => {
  const e = 8 + i * 20;
  header.writeUInt32BE(t.cputype, e);
  header.writeUInt32BE(t.cpusubtype, e + 4);
  header.writeUInt32BE(offset, e + 8);
  header.writeUInt32BE(t.data.length, e + 12);
  header.writeUInt32BE(14, e + 16); // 2^14 = 16384

  if (offset > cursor) parts.push(Buffer.alloc(offset - cursor));
  parts.push(t.data);
  cursor = offset + t.data.length;
  offset = Math.ceil(cursor / ALIGN) * ALIGN;
});

fs.writeFileSync(out, Buffer.concat(parts));
console.log(`写出 ${out}：${thins.length} 个 slice，${(fs.statSync(out).size / 1024).toFixed(0)} KB`);
