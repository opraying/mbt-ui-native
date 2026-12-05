///|
fn UIKitSurface::ensure_pan_gesture(
  self : UIKitSurface,
  node : UIKitNode,
) -> Unit {
  if !is_uikit_available() {
    return
  }
  if !node.pan_enabled {
    match node.pan_recognizer_sub {
      Some(sub) => {
        sub.cancel()
        node.pan_recognizer_sub = None
      }
      None => ()
    }
    match node.pan_recognizer_gr {
      Some(gr) => {
        node.view.remove_gesture_recognizer(gr.as_uigesturerecognizer())
        node.pan_recognizer_gr = None
      }
      None => ()
    }
    return
  }
  if node.pan_recognizer_gr is Some(_) {
    return
  }
  let node_id = node.id
  let pan = @UIKit.UIPanGestureRecognizer::new()
  let sub = pan.on_pan(fn(p) {
    let gr = p.as_uigesturerecognizer()
    let st = gr.state()
    let loc = gr.location_in_view(Some(self.root_view))
    let tr = p.translation_in_view(Some(self.root_view))
    let vel = p.velocity_in_view(Some(self.root_view))
    let touches = gr.number_of_touches().to_int()
    let (dx, dy) = match node.pan_axis {
      Horizontal => (tr.x, 0.0)
      Vertical => (0.0, tr.y)
      Any => (tr.x, tr.y)
    }
    let g : @UiNative.PanGesture = {
      x0: loc.x - dx,
      y0: loc.y - dy,
      move_x: loc.x,
      move_y: loc.y,
      dx,
      dy,
      vx: vel.x,
      vy: vel.y,
      active_touches: touches,
    }
    if st == @UIKit.UIGestureRecognizerState::began() {
      self.emit_event(node_id, Pan(Start, g))
    } else if st == @UIKit.UIGestureRecognizerState::changed() {
      self.emit_event(node_id, Pan(Move, g))
    } else if st == @UIKit.UIGestureRecognizerState::ended() {
      self.emit_event(node_id, Pan(End, g))
    } else if st == @UIKit.UIGestureRecognizerState::cancelled() ||
      st == @UIKit.UIGestureRecognizerState::failed() {
      self.emit_event(node_id, Pan(Cancel, g))
    }
  })
  node.view.add_gesture_recognizer(pan.as_uigesturerecognizer())
  node.pan_recognizer_gr = Some(pan)
  node.pan_recognizer_sub = Some(sub)
}

///|
fn UIKitSurface::position_popover_overlay(
  self : UIKitSurface,
  node : UIKitNode,
) -> Unit {
  guard node.popover_overlay is Some(overlay) else { return }
  let root_b = self.root_view.bounds()
  let pw = node.popover_width.max(120.0)
  let ph = node.popover_height.max(60.0)
  // Compute anchor origin relative to root_view by walking parent frames.
  let mut ax = node.last_frame.x
  let mut ay = node.last_frame.y
  let mut cur_parent = node.parent_id
  let mut guard_depth = 0
  while cur_parent > 0 && guard_depth < 64 {
    match self.nodes.get(cur_parent) {
      Some(p) => {
        ax += p.last_frame.x
        ay += p.last_frame.y
        cur_parent = p.parent_id
      }
      None => break
    }
    guard_depth += 1
  }
  let desired_x = ax
  let desired_y = ay + node.last_frame.h + 6.0
  let max_x = (root_b.size.width - pw - 12.0).max(12.0)
  let max_y = (root_b.size.height - ph - 12.0).max(12.0)
  let clamped_x = desired_x.max(12.0).min(max_x)
  let clamped_y = desired_y.max(12.0).min(max_y)
  overlay.set_frame(@CoreFoundation.CGRect::new(clamped_x, clamped_y, pw, ph))
  node.content_view.set_frame(@CoreFoundation.CGRect::new(0.0, 0.0, pw, ph))
  match node.popover_backdrop {
    Some(bd) => bd.as_uiview().set_frame(root_b)
    None => ()
  }
}

///|
fn UIKitSurface::open_popover_overlay(
  self : UIKitSurface,
  node : UIKitNode,
) -> Unit {
  if node.kind != Popover {
    return
  }
  let root_b = self.root_view.bounds()
  let backdrop = match node.popover_backdrop {
    Some(b) => b
    None => {
      let b = @UIKit.UIButton::button_with_type(@UIKit.UIButtonType::custom())
      b.as_uiview().set_frame(root_b)
      b
      .as_uiview()
      .set_background_color(@UIKit.UIColor::black_color().with_alpha(0.08))
      let node_id = node.id
      let sub = b.on_click(fn(_) {
        if !node.applying.val {
          self.close_popover_overlay(node)
          self.emit_event(node_id, Dismiss)
        }
      })
      node.subs.push(sub)
      node.popover_backdrop = Some(b)
      b
    }
  }
  let overlay = match node.popover_overlay {
    Some(o) => o
    None => {
      let o = @UIKit.UIView::new_with_frame(
        @CoreFoundation.CGRect::new(
          0.0,
          0.0,
          node.popover_width,
          node.popover_height,
        ),
      )
      o
      .layer()
      .set_shadow(
        r=0.0,
        g=0.0,
        b=0.0,
        a=1.0,
        opacity=0.2,
        offset_x=0.0,
        offset_y=6.0,
        radius=14.0,
      )
      o.add_subview(node.content_view)
      node.popover_overlay = Some(o)
      o
    }
  }
  self.apply_node_chrome(node)
  self.root_view.add_subview(backdrop.as_uiview())
  self.root_view.add_subview(overlay)
  self.root_view.bring_subview_to_front(backdrop.as_uiview())
  self.root_view.bring_subview_to_front(overlay)
  self.position_popover_overlay(node)
  node.popover_shown = true
}

///|
fn UIKitSurface::close_popover_overlay(
  _self : UIKitSurface,
  node : UIKitNode,
) -> Unit {
  match node.popover_overlay {
    Some(o) => o.remove_from_superview()
    None => ()
  }
  match node.popover_backdrop {
    Some(b) => b.as_uiview().remove_from_superview()
    None => ()
  }
  node.popover_shown = false
}

///|
fn UIKitSurface::ensure_hover_gesture(
  self : UIKitSurface,
  node : UIKitNode,
) -> Unit {
  if !is_uikit_available() {
    return
  }
  let want = node.hover_enabled ||
    (node.tracked_states & @UiNativeReconciler.TRACKED_STATE_HOVERED) != 0U
  if !want {
    match node.hover_recognizer_sub {
      Some(sub) => {
        sub.cancel()
        node.hover_recognizer_sub = None
      }
      None => ()
    }
    match node.hover_recognizer_gr {
      Some(gr) => {
        node.view.remove_gesture_recognizer(gr.as_uigesturerecognizer())
        node.hover_recognizer_gr = None
      }
      None => ()
    }
    node.is_hovered = false
    return
  }
  if node.hover_recognizer_gr is Some(_) {
    return
  }
  let node_id = node.id
  let hover = @UIKit.UIHoverGestureRecognizer::new()
  let sub = hover
    .as_uigesturerecognizer()
    .on_action(fn(gr) {
      let st = gr.state()
      if st == @UIKit.UIGestureRecognizerState::began() ||
        st == @UIKit.UIGestureRecognizerState::changed() {
        if !node.is_hovered {
          node.is_hovered = true
          self.emit_event(node_id, Hover(true))
        }
      } else if st == @UIKit.UIGestureRecognizerState::ended() ||
        st == @UIKit.UIGestureRecognizerState::cancelled() ||
        st == @UIKit.UIGestureRecognizerState::failed() {
        if node.is_hovered {
          node.is_hovered = false
          self.emit_event(node_id, Hover(false))
        }
      }
    })
  node.view.add_gesture_recognizer(hover.as_uigesturerecognizer())
  node.hover_recognizer_gr = Some(hover)
  node.hover_recognizer_sub = Some(sub)
}

///|
fn UIKitSurface::set_tracked_states(
  self : UIKitSurface,
  node_id : Int32,
  mask : UInt32,
) -> Unit {
  match self.nodes.get(node_id) {
    Some(node) =>
      if node.tracked_states != mask {
        node.tracked_states = mask
        self.ensure_hover_gesture(node)
      }
    None => ()
  }
}
