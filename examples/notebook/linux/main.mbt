///|
/// Pure-native Linux GTK4 executable entry point for the Kestrel Travel Notebook.
/// Mounts the exact same `@app.notebook_app()` component via `UiGtk`.

///|
fn main {
  @Gtk.run_app("org.opraying.ui-native.notebook", on_activate=fn(app) {
    let win = @Gtk.ApplicationWindow::new(app)
    win.set_title("Kestrel Travel Notebook")
    win.set_default_size(1280, 820)
    let (surface, root) = @UiGtk.mount_gtk_window(
      win.as_gtk_window(),
      @app.notebook_app(),
      (),
    )
    let close_sub = win
      .as_gtk_window()
      .on_close_request(fn(_) {
        root.dispose()
        surface.close()
        false
      })
    ignore(close_sub)
    win.present()
  })
}
