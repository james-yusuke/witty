module renderer

import configpkg
import font
import font.shaper as fontshaper
import log
import sync

pub struct SoftwareAPI {
mut:
	blending configpkg.AlphaBlending
}

// The shared renderer stores these handles for its GPU backends.
pub struct SoftwareResources {
mut:
	grayscale_modified u64
	color_modified     u64
}

fn (mut resources SoftwareResources) deinit() {}

fn (mut api SoftwareAPI) deinit() {}

fn (mut image Image) upload(_ &SoftwareAPI) ! {
	return error('GPU image upload is unavailable with the software renderer')
}

fn Renderer.init_software(opts RendererOpts) !Renderer {
	shaper := fontshaper.NativeShaper.init_backend(opts.font_grid.backend(), font.ShaperOptions{
		features: opts.config.font_features
	})!
	mut result := Renderer{
		draw_mutex:        sync.new_mutex()
		surface_mailbox:   opts.surface_mailbox
		api:               SoftwareAPI{ blending: opts.config.blending }
		images:            ImageRenderState.empty()
		config:            opts.config
		grid_metrics:      opts.font_grid.metrics
		size:              opts.size
		font_grid:         opts.font_grid
		font_shaper:       shaper
		font_shaper_cache: font.ShaperCache.init()
		uniforms:          Uniforms{
			min_contrast: opts.config.min_contrast
			cursor_pos:   [u16(0xffff), u16(0xffff)]!
			bg_color:     [opts.config.background.r, opts.config.background.g,
				opts.config.background.b, u8(255)]!
		}
	}
	if opts.config.custom_shaders.items.len > 0 {
		log.warn('Custom shaders require a GPU renderer')
	}
	result.update_font_grid_uniforms()
	result.update_screen_size_uniforms()
	return result
}

// draw_software_frame writes a terminal frame to a compositor-owned BGRA buffer.
pub fn (mut r Renderer) draw_software_frame(pixels voidptr, width u32, height u32, force bool) bool {
	r.draw_mutex.lock()
	defer { r.draw_mutex.unlock() }
	if width != r.size.screen.width || height != r.size.screen.height {
		// The I/O and renderer threads apply a pane resize asynchronously.
		return false
	}
	if !force && !r.cells_rebuilt {
		return false
	}
	u := &r.uniforms
	p := u.padding_extend
	padding := u32(p.left) | (u32(p.right) << 1) | (u32(p.up) << 2) | (u32(p.down) << 3)
	mut grid := r.font_grid
	grid.lock.rlock()
	defer { grid.lock.runlock() }
	frame := C.witty_raster_frame{
		pixels:           pixels
		width:            i32(width)
		height:           i32(height)
		stride:           uint(width)
		cell_width:       i32(r.size.cell.width)
		cell_height:      i32(r.size.cell.height)
		columns:          i32(u.grid_size[0])
		rows:             i32(u.grid_size[1])
		glyph_x:          i32(r.size.padding.left)
		glyph_y:          i32(r.size.padding.top)
		background_x:     i32(u.grid_padding[3])
		background_y:     i32(u.grid_padding[0])
		padding_extend:   padding
		minimum_contrast: u.min_contrast
		cursor_col:       u.cursor_pos[0]
		cursor_row:       u.cursor_pos[1]
		background:       [u.bg_color[0], u.bg_color[1], u.bg_color[2], u8(255)]!
		cursor:           u.cursor_color
		cursor_wide:      u.bools.cursor_wide
		srgb_output:      true
		bg_cells:         r.cells.bg_cells.data
		bg_count:         uint(r.cells.bg_cells.len)
		grayscale:        grid.atlas_grayscale.data.data
		color:            grid.atlas_color.data.data
		grayscale_size:   grid.atlas_grayscale.size
		color_size:       grid.atlas_color.size
	}
	C.witty_window_raster_background(&frame)
	for glyphs in r.cells.fg_rows.lists {
		if glyphs.len > 0 {
			C.witty_window_raster_glyphs(&frame, glyphs.data, uint(glyphs.len))
		}
	}
	r.cells_rebuilt = false
	return true
}
