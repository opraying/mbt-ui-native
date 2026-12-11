///|
priv struct HostCapsModel {
  zoom_count : Int32
  last_scale : Double
  surface_id : UInt32
}

///|
priv enum HostCapsMsg {
  Zoomed(@UiNative.ZoomGesture)
  PanMoved
}

///|
test "UiAppKit + UiNative Phase10 cursor, on_zoom, and gpu_surface IOSurface mirror" {
  let win = @UiAppKit.make_vibrant_window(
    title="UiNative Phase10 Caps",
    width=480.0,
    height=320.0,
    fit_screen=false,
  )
  let gpu_ref : Ref[@UiAppKit.AppKitGpuRegistry?] = { val: None, }
  let pub_ = @UiAppKit.AppKitIOSurfacePublisher::new()
  let sid = pub_.publish_rgba8(16, 8, Bytes::make(16 * 8 * 4, b'\xCC')).unwrap()

  let comp : @Ui.UiComp[Unit, HostCapsModel, HostCapsMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "HostCapsDemo",
    init=fn(ctx) {
      ctx.set({ zoom_count: 0, last_scale: 1.0, surface_id: sid, })
    },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        Zoomed(g) =>
          ctx.set({ ..m, zoom_count: m.zoom_count + 1, last_scale: g.scale, })
        PanMoved => ctx.set(m)
      }
    },
    view=fn(_ctx, m) {
      @UiNative.vstack(spacing=8.0, padding=@UiNative.Insets::all(12.0), [
        @UiNative.cursor(
          @UiNative.box(class="w-[8px] h-[80px]", testid="caps-divider", []),
          "colResize",
        ),
        @UiNative.pan(
          @UiNative.box(class="w-[120px] h-[80px]", testid="caps-orbit", []),
          cursor="openHand",
          drag_cursor="closedHand",
          on_move=fn(_) { PanMoved },
        ),
        @UiNative.on_zoom(
          @UiNative.gpu_surface(
            width=200.0,
            height=120.0,
            iosurface_id=m.surface_id,
            contents_gravity="resizeAspect",
            testid="caps-mirror",
          ),
          fn(g) { Zoomed(g) },
        ),
      ])
    },
  )

  let (surface, root) = @UiAppKit.mount_window(win, comp, (), motion=false, setup_session=fn(
    s,
    sess,
  ) {
    gpu_ref.val = Some(@UiAppKit.register_gpu_view(s, sess))
  })
  root.flush()
  root.relayout()

  let div_v = surface
    .view_of(surface.node_by_testid("caps-divider").unwrap())
    .unwrap()
  let orb_v = surface
    .view_of(surface.node_by_testid("caps-orbit").unwrap())
    .unwrap()
  win.reset_cursor_rects()
  assert_true(div_v.cursor() == Some(@AppKit.NSCursor::resize_left_right()))
  assert_true(orb_v.cursor() == Some(@AppKit.NSCursor::open_hand()))

  let g = @UiHostCore.ZoomGesture::make(
    phase=Move,
    source=Pinch,
    delta=0.25,
    x=64.0,
    y=40.0,
  )
  assert_true(surface.zoom_testid("caps-mirror", g))
  root.flush()
  assert_eq(root.model().zoom_count, 1)
  assert_eq(root.model().last_scale, 1.25)

  let mirror_host = surface.node_by_testid("caps-mirror").unwrap()
  let gpu_reg = gpu_ref.val.unwrap()
  assert_eq(gpu_reg.iosurface_id_of(mirror_host), sid)
  assert_true(
    gpu_reg.metal_layer_of(mirror_host).unwrap().as_calayer().contents()
    is Some(_),
  )

  pub_.dispose()
  root.dispose()
}
