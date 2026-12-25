import eslintReact from '@eslint-react/eslint-plugin'
import next from '@next/eslint-plugin-next'
import { defineConfig, globalIgnores } from 'eslint/config'
import eslintConfigPrettier from 'eslint-config-prettier'
import jsxA11y from 'eslint-plugin-jsx-a11y-x'
import tseslint from 'typescript-eslint'

export default defineConfig([
  globalIgnores(['.next/**', 'next-env.d.ts', 'types/api-schema.ts']),
  {
    files: ['**/*.{ts,tsx,mts}'],
    extends: [
      tseslint.configs.recommended,
      next.configs['core-web-vitals'],
      eslintReact.configs['recommended-typescript'],
      jsxA11y.configs.recommended,
    ],
    rules: {
      '@typescript-eslint/consistent-type-imports': 'error',
      // 更新の経路と他サイトからの操作への守りを Rails の API だけに置く。
      'no-restricted-imports': ['error', { paths: ['next/image', 'next/server'] }],
      'no-restricted-syntax': [
        'error',
        {
          selector: "ExpressionStatement[directive='use server']",
          message: 'Server Actions は使わず、ブラウザから Rails の API を呼ぶ。',
        },
      ],
    },
  },
  {
    files: ['app/**/route.ts', 'pages/api/**', 'proxy.ts'],
    rules: {
      'no-restricted-syntax': [
        'error',
        { selector: 'Program', message: 'Next.js に独自の API を作らず、Rails の API に置く。' },
      ],
    },
  },
  eslintConfigPrettier,
])
