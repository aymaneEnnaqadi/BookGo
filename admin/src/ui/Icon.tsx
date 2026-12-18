/** An icon of the font made by scripts/subset-icons.py: add its name there first. */
export type IconName =
  | 'check_circle_rounded'
  | 'check_rounded'
  | 'chevron_left_rounded'
  | 'chevron_right_rounded'
  | 'error_outline_rounded'
  | 'expand_more_rounded'
  | 'fact_check_rounded'
  | 'flag_rounded'
  | 'group_rounded'
  | 'info_outline_rounded'
  | 'logout_rounded'
  | 'refresh_rounded'
  | 'sell_rounded'
  | 'two_wheeler_rounded'
  | 'visibility_off_rounded'
  | 'visibility_rounded';

export function Icon({ name }: { name: IconName }) {
  return <i className={`icon i-${name}`} aria-hidden="true" />;
}
