const fs = require('fs');
const p = f => 'src/' + f;
const js = ['photos.js', 'app-data.js', 'utils.js', 'art.js', 'owner.js', 'site.js', 'dialogs.js']
  .map(f => fs.readFileSync(p(f), 'utf8'))
  .join('\n');
const css = ['styles-base.css', 'styles-app.css', 'styles-site.css', 'styles-dialogs.css']
  .map(f => fs.readFileSync(p(f), 'utf8'))
  .join('\n');

const head = fs.readFileSync(p('head-top.html'), 'utf8');
const body = fs.readFileSync(p('body-start.html'), 'utf8');
const html = head + css + '\n' + body + js + '\n</script>\n</body>\n</html>\n';

fs.writeFileSync('dist/index.html', html);
fs.writeFileSync('dist/bundle.js', js);
console.log('index.html', (html.length / 1024 / 1024).toFixed(2) + ' MB');
