import { createTheme, virtualColor } from '@mantine/core'

import classes from './theme.module.css'

import type { CSSVariablesResolver } from '@mantine/core'

export const theme = createTheme({
  primaryColor: 'primary',
  // 明るい配色は濃い色に白い文字、暗い配色は淡い色に黒い文字を載せる。
  primaryShade: { light: 7, dark: 3 },
  autoContrast: true,
  white: '#fdfcfb',
  black: '#1c1f25',
  colors: {
    // 塗りつぶしたときの文字の色を明暗で変えられるのは、virtualColor の色だけである。
    primary: virtualColor({ name: 'primary', light: 'blue', dark: 'blue' }),
    danger: virtualColor({ name: 'danger', light: 'red', dark: 'red' }),
    blue: [
      '#eff6fd',
      '#deedfd',
      '#bfdbf8',
      '#8bc0f6',
      '#6baae9',
      '#488acb',
      '#2c6fae',
      '#165891',
      '#0c4779',
      '#0a375e',
    ],
    red: [
      '#fff1ef',
      '#ffe2de',
      '#ffc5bf',
      '#ff938b',
      '#fe736c',
      '#de4e4b',
      '#be2e31',
      '#ac2529',
      '#840714',
      '#67080f',
    ],
    green: [
      '#eff8f2',
      '#def1e4',
      '#bee2c9',
      '#87cda0',
      '#65ba85',
      '#3f9b65',
      '#1c7f4c',
      '#006738',
      '#00542b',
      '#004121',
    ],
    yellow: [
      '#faf4ed',
      '#f5e9d9',
      '#ebd4b5',
      '#ddb276',
      '#cd9a51',
      '#ae7b28',
      '#926000',
      '#7e5000',
      '#633b00',
      '#4d2e00',
    ],
    gray: [
      '#faf9f5',
      '#f5f3f0',
      '#e9e8e4',
      '#dfdeda',
      '#cccac7',
      '#898c92',
      '#606369',
      '#4a4d53',
      '#303338',
      '#1c1f24',
    ],
    dark: [
      '#e1e5ea',
      '#c7cbd0',
      '#a8abb0',
      '#83868b',
      '#31363d',
      '#272c32',
      '#1e2228',
      '#15181f',
      '#0e1218',
      '#080b11',
    ],
  },
  fontFamily:
    "system-ui, -apple-system, 'Hiragino Sans', 'Noto Sans JP', 'Yu Gothic UI', Meiryo, sans-serif",
  headings: {
    sizes: {
      h1: { fontSize: '1.5rem', lineHeight: '1.35' },
      h2: { fontSize: '1.125rem', lineHeight: '1.4' },
      h3: { fontSize: '1rem', lineHeight: '1.5' },
    },
  },
  respectReducedMotion: true,
  components: {
    Badge: { defaultProps: { tt: 'none', fw: 600 } },
    Input: { classNames: { wrapper: classes.inputWrapper } },
    Checkbox: { classNames: { input: classes.checkInput } },
    Radio: { classNames: { radio: classes.checkInput } },
  },
})

// 既定の淡い背景は、暗い配色では画面の背景より暗く沈む。
const darkLightVariables = Object.fromEntries(
  ['primary', 'danger', 'blue', 'red', 'green', 'yellow', 'gray'].flatMap((color) =>
    [
      ['light', 18],
      ['light-hover', 26],
    ].map(([name, percent]) => [
      `--mantine-color-${color}-${name}`,
      `color-mix(in srgb, var(--mantine-color-${color}-3) ${percent}%, var(--mantine-color-body))`,
    ]),
  ),
)

export const cssVariablesResolver: CSSVariablesResolver = () => ({
  variables: {},
  light: {
    '--mantine-color-error': 'var(--mantine-color-red-7)',
    '--mantine-color-placeholder': 'var(--mantine-color-gray-6)',
  },
  dark: {
    ...darkLightVariables,
    '--mantine-color-error': 'var(--mantine-color-red-3)',
    '--mantine-color-placeholder': 'var(--mantine-color-dark-2)',
  },
})
