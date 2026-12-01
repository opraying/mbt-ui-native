/// - **Overlay**: builder-values — Native `Image` and `ImageBackground` widgets with zero-copy `Bytes`, local file path, and SF Symbol / icon sources.

///|
/// Source for a native `Image` widget (`FilePath`, raw PNG/JPEG `RawBytes`, or platform `Symbol`).
#derive(Eq, Debug)
pub(all) enum ImageSource {
  FilePath(String)
  RawBytes(Bytes)
  Symbol(String)
}

///|
pub impl Show for ImageSource with fn output(self, logger) {
  match self {
    FilePath(p) => logger.write_string("FilePath(\{p})")
    RawBytes(b) => logger.write_string("RawBytes(len=\{b.length()})")
    Symbol(s) => logger.write_string("Symbol(\{s})")
  }
}

///|
let image_bytes_store : Map[String, Bytes] = Map([])

///|
let next_image_bytes_id : Ref[Int32] = Ref(1)

///|
/// Register raw PNG/JPEG `Bytes` in the process-local zero-copy image store and return its key (`"bytes:<id>"`).
pub fn register_image_bytes(data : Bytes) -> String {
  let id = next_image_bytes_id.val
  next_image_bytes_id.val += 1
  let key = "bytes:\{id}"
  image_bytes_store[key] = data
  key
}

///|
/// Look up raw image `Bytes` previously encoded by `ImageSource::to_wire`.
pub fn lookup_image_bytes(wire : String) -> Bytes? {
  image_bytes_store.get(wire)
}

///|
/// Encode `ImageSource` into its wire string (`"file:<path>"`, `"symbol:<name>"`, or `"bytes:<id>"`).
pub fn ImageSource::to_wire(self : ImageSource) -> String {
  match self {
    FilePath(path) => "file:" + path
    Symbol(name) => "symbol:" + name
    RawBytes(data) => register_image_bytes(data)
  }
}

///|
/// Decode a wire string produced by `ImageSource::to_wire` back into `ImageSource?`.
pub fn ImageSource::from_wire(raw : String) -> ImageSource? {
  if raw.has_prefix("file:") {
    Some(FilePath(raw[5:].to_owned()))
  } else if raw.has_prefix("symbol:") {
    Some(Symbol(raw[7:].to_owned()))
  } else if raw.has_prefix("bytes:") {
    match image_bytes_store.get(raw) {
      Some(data) => Some(RawBytes(data))
      Option::None => Option::None
    }
  } else if !raw.is_empty() {
    Some(FilePath(raw))
  } else {
    Option::None
  }
}

///|
/// Native image widget (`ui:image`) supporting local file paths, raw PNG/JPEG `Bytes`,
/// and SF Symbol / freedesktop icon sources with `ImageFit`, `corner_radius`, and `tint`.
pub fn[Msg, R] image(
  source : ImageSource,
  fit~ : ImageFit = Contain,
  corner_radius? : Double,
  tint? : ColorToken,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  align? : Align,
  surface? : SurfaceToken,
  border? : Bool,
  alt? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b : @Ui.ViewBuilder[Msg, R] = @Ui.ViewBuilder::make(Image.tag())
    .prop_str("image_source", source.to_wire())
    .prop_str("image_fit", fit.to_token())
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    Option::None => ()
  }
  match alt {
    Some(s) if !s.is_empty() => b = b.prop_str("placeholder", s)
    _ => ()
  }
  b = apply_identity(
    apply_layout(
      b,
      align?,
      grow?,
      flex_grow?,
      flex_shrink?,
      width?,
      height?,
      min_width?,
      max_width?,
      min_height?,
      max_height?,
      surface?,
      corner_radius?,
      border?,
    ),
    key,
    testid,
    ref_,
    tooltip,
    Option::None,
  )
  b.children([])
}

///|
/// Overlay container rendering `source` as a full-bleed background `image` beneath `children`
/// (`@effect/ui-native/kit/ImageBackground`).
pub fn[Msg, R] image_background(
  source : ImageSource,
  fit~ : ImageFit = Cover,
  corner_radius? : Double,
  tint? : ColorToken,
  padding? : Insets,
  spacing? : Double,
  align? : Align,
  justify? : Justify,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  surface? : SurfaceToken,
  border? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let bg = image(
    source,
    fit~,
    corner_radius?,
    tint?,
    grow=true,
    key="__image_bg_layer",
  )
  let fg = vstack(
    spacing?,
    padding?,
    align?,
    justify?,
    grow=true,
    key="__image_fg_layer",
    children,
  )
  zstack(
    align=Stretch,
    grow?,
    flex_grow?,
    flex_shrink?,
    width?,
    height?,
    min_width?,
    max_width?,
    min_height?,
    max_height?,
    surface?,
    corner_radius?,
    border?,
    key?,
    testid?,
    ref_?,
    tooltip?,
    [bg, fg],
  )
}
