import { Fragment } from 'react'

import { splitByMatch } from '../lib/match'

import classes from './MarkedText.module.css'

interface Props {
  query: string
  children: string
}

export function MarkedText({ query, children }: Props) {
  return splitByMatch(children, query).map(({ start, text, matched }) =>
    matched ? (
      <mark key={start} className={classes.mark}>
        {text}
      </mark>
    ) : (
      <Fragment key={start}>{text}</Fragment>
    ),
  )
}
