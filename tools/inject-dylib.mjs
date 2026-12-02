import fs from 'node:fs';

// 往 Mach-O（含 fat）里插入一条 LC_LOAD_DYLIB，只用 header 与第一个 section 之间的空隙，
// 不移动任何现有数据，插完用 ldid 重签即可。
//
// 用法: node inject-dylib.mjs <二进制> <dylib路径> [输出]

const [file, dylibPath, outFile = file] = process.argv.slice(2);
if (!file || !dylibPath) {
  console.error('用法: node inject-dylib.mjs <二进制> <dylib路径> [输出]');
  process.exit(2);
}

const buf = fs.readFileSync(file);
const nameBuf = Buffer.from(dylibPath + '\0', 'utf8');
const cmdSize = Math.ceil((24 + nameBuf.length) / 8) * 8;

function injectThin(base, end) {
  const magic = buf.readUInt32LE(base);
  if (magic !== 0xfeedfacf) throw new Error('不是 thin arm64 Mach-O');
  const ncmds = buf.readUInt32LE(base + 16);
  const sizeofcmds = buf.readUInt32LE(base + 20);

  let off = base + 32;
  let firstSection = Infinity;
  for (let i = 0; i < ncmds; i++) {
    const cmd = buf.readUInt32LE(off), size = buf.readUInt32LE(off + 4);
    if (cmd === 0x0c) {
      const nameOff = buf.readUInt32LE(off + 8);
      const existing = buf.slice(off + nameOff, off + size).toString().replace(/\0.*$/, '');
      if (existing === dylibPath) return { skipped: true };
    }
    if (cmd === 0x19) {
      const nsects = buf.readUInt32LE(off + 64);
      for (let j = 0; j < nsects; j++) {
        const s = off + 72 + j * 80;
        const sOff = buf.readUInt32LE(s + 48);
        const sSize = Number(buf.readBigUInt64LE(s + 40));
        if (sOff > 0 && sSize > 0 && sOff < firstSection) firstSection = sOff;
      }
    }
    if (size <= 0) throw new Error('load command 解析失败');
    off += size;
  }

  const insertAt = base + 32 + sizeofcmds;
  if (insertAt + cmdSize > base + firstSection) {
    throw new Error(`空隙不足：需要 ${cmdSize}，可用 ${firstSection - (32 + sizeofcmds)}`);
  }

  const cmd = Buffer.alloc(cmdSize, 0);
  cmd.writeUInt32LE(0x0c, 0);            // LC_LOAD_DYLIB
  cmd.writeUInt32LE(cmdSize, 4);
  cmd.writeUInt32LE(24, 8);              // name offset
  cmd.writeUInt32LE(2, 12);              // timestamp
  cmd.writeUInt32LE(0x10000, 16);        // current version
  cmd.writeUInt32LE(0x10000, 20);        // compatibility version
  nameBuf.copy(cmd, 24);
  cmd.copy(buf, insertAt);

  buf.writeUInt32LE(ncmds + 1, base + 16);
  buf.writeUInt32LE(sizeofcmds + cmdSize, base + 20);
  return { skipped: false, cmdSize };
}

const magicBE = buf.readUInt32BE(0);
if (magicBE === 0xcafebabe || magicBE === 0xcafebabf) {
  const nfat = buf.readUInt32BE(4);
  console.log(`fat: ${nfat} 个 slice`);
  for (let i = 0; i < nfat; i++) {
    const e = 8 + i * 20;
    const off = buf.readUInt32BE(e + 8);
    const res = injectThin(off);
    console.log(`  slice ${i} @${off}: ${res.skipped ? '已存在，跳过' : '已插入 ' + res.cmdSize + ' 字节'}`);
  }
} else {
  const res = injectThin(0);
  console.log(res.skipped ? '已存在，跳过' : `已插入 ${res.cmdSize} 字节`);
}

fs.writeFileSync(outFile, buf);
console.log('写出', outFile);
