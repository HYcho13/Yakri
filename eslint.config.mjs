import globals from './apps/pharmacy_portal/node_modules/globals/index.js';
export default [{
  files: ['apps/patient_app/assets/presentation/*.js', 'scripts/presentation/*.mjs', 'scripts/presentation/*.cjs'],
  languageOptions: { ecmaVersion: 'latest', sourceType: 'script', globals: { ...globals.browser, ...globals.node } },
  rules: { 'no-unreachable': 'error', 'no-dupe-args': 'error', 'no-dupe-keys': 'error', 'valid-typeof': 'error' },
}, { files: ['scripts/presentation/*.mjs'], languageOptions: { sourceType: 'module' } }];
