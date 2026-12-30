import classes from './tileColor.module.css'

const COLOR_CLASSES = [
  classes.tile1,
  classes.tile2,
  classes.tile3,
  classes.tile4,
  classes.tile5,
  classes.tile6,
]

export function tileColorClass(id: number): string {
  return COLOR_CLASSES[id % COLOR_CLASSES.length]
}
