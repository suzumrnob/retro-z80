// MSX: C-BIOS から文字の形を取り出し、カートリッジ用の C-BIOS を rom-msx.js に足す
import fs from 'node:fs';const rd=f=>fs.readFileSync(new URL('../msx/'+f,import.meta.url));
export const cgfont=()=>{const b=rd('cbios_main_msx1_jp.rom'),a=b[4]|b[5]<<8,f=b.subarray(a,a+2048);let o='CGFONT:\n';for(let i=0;i<2048;i+=16)o+=' DB '+[...f.subarray(i,i+16)].join(',')+'\n';return o};
export const cbiosJs=()=>`// C-BIOS 0.35: Copyright (c) 2002-2005 BouKiCHi and others. BSD style license (LICENSES/C-BIOS.txt)\nROMS.cbios=${JSON.stringify({main:rd('cbios_main_msx1_jp.rom').toString('base64'),logo:rd('cbios_logo_msx1.rom').toString('base64')})};\n`;
