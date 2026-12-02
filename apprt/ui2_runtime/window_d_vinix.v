module ui2_runtime

import internal_os
import terminal
import ui2

struct PaneCursor {}

fn run_window(mut app App) {
	config := app.runtime.config
	ui2.set_window_decorated(app.screenshot == '' && config.window_decoration != .none_)
	ui2.witty_vinix_callbacks(vinix_ready, window_cleanup, vinix_key, vinix_pointer)
	ui2.run_window('Witty', 800, 600, build_screen, handle_control)
}

fn vinix_ready(request_fd int, response_fd int) {
	for fd in [request_fd, response_fd] {
		internal_os.set_cloexec(fd) or {
			g_app.failure = err
			ui2.quit()
			return
		}
	}
	window_ready(unsafe { nil })
}

fn initial_window_scale() f64 { return 1.0 }

fn identify_window(_ string) {}

fn set_initial_window_size(_ u32, _ u32) bool { return false }

fn set_window_title(_ string) {}

fn toggle_fullscreen() bool { return ui2.toggle_maximize_window() }

fn (mut pane Pane) set_mouse_shape(_ terminal.MouseShape) {}

fn set_mouse_visible(_ bool) {}

fn quit_window() { ui2.quit() }

fn update_mouse_cursor(_ PaneCursor) {}
