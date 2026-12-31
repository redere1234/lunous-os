-- Lunous OS widgets: shared window settings (transparent card, rounded by picom)
lunous = {
  background = false, double_buffer = true, update_interval = 2,
  own_window = true, own_window_type = 'normal', own_window_class = 'lunous-widget',
  own_window_hints = 'undecorated,below,sticky,skip_taskbar,skip_pager',
  own_window_argb_visual = true, own_window_argb_value = 205, own_window_colour = '120e1e',
  own_window_transparent = false, draw_borders = false, draw_shades = false, draw_outline = false,
  use_xft = true, font = 'Inter:size=10', override_utf8_locale = true,
  default_color = '#ece6ff', color1 = '#b98cff', color2 = '#8f86ad', color3 = '#ff8fb3',
  border_inner_margin = 16, border_outer_margin = 0, alignment = 'top_right',
  cpu_avg_samples = 2, no_buffers = true, text_buffer_size = 2048,
}
function lunous_config(extra)
  local c = {}
  for k, v in pairs(lunous) do c[k] = v end
  for k, v in pairs(extra) do c[k] = v end
  if os.getenv('LUNOUS_SIN_COMPOSITOR') == '1' then
    c.own_window_argb_visual = false; c.own_window_transparent = true; c.own_window_type = 'desktop'
  end
  return c
end
