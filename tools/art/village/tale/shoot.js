// node shoot.js WORK_DIR OUT_DIR : each puppet's vectors become a picture with a clear ground
const { chromium } = require('playwright'); const fs = require('fs');
(async () => {
  const [work, out] = process.argv.slice(2); const pages = JSON.parse(fs.readFileSync(work + '/pages.json'));
  const b = await chromium.launch(); 
  for (const [name, [w, h]] of Object.entries(pages)) {
    const p = await b.newPage({ viewport: { width: w, height: h } });
    await p.setContent('<body style="margin:0;background:transparent">' + fs.readFileSync(`${work}/${name}.svg`, 'utf8')); await p.screenshot({ path: `${out}/${name}.png`, omitBackground: true }); await p.close();
  }
  await b.close(); console.log(Object.keys(pages).length, 'puppets');
})();
