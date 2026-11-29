import { readFileSync, statSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';

const here = dirname(fileURLToPath(import.meta.url));
const supplied = process.argv[2];
if (!supplied) {
  console.error('Usage: node configure-mobile-wrapper.mjs <https-app-url>');
  process.exit(2);
}

let appUrl;
try {
  appUrl = new URL(supplied);
} catch {
  throw new TypeError('The mobile app URL must be a valid HTTPS URL');
}
if (
  appUrl.protocol !== 'https:' ||
  appUrl.username ||
  appUrl.password ||
  appUrl.pathname !== '/' ||
  appUrl.search ||
  appUrl.hash
) {
  throw new TypeError(
    'Use the HTTPS origin of the deployed app, without a path or credentials',
  );
}

const configPath = join(here, 'config.xml');
const previous = readFileSync(configPath, 'utf8');
const contentTag = /<content\s+src="[^"]*"\s*\/>/;
if (!contentTag.test(previous))
  throw new Error('Cordova config is missing its content URL');
const origin = appUrl.origin;
const config = previous
  .replace(contentTag, `<content src="${origin}/" />`)
  .replace(/\s*<allow-navigation href="[^"]*"\s*\/>/g, '')
  .replace(
    /(<content\s+src="[^"]*"\s*\/>)/,
    `$1\n    <allow-navigation href="${origin}/*" />`,
  );
writeFileSync(configPath, config, { mode: statSync(configPath).mode });
