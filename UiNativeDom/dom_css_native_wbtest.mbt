///|
test "Wave 5 UiNativeDom wbtest: same_origin_router_path_native and strip_url_hash_native" {
  assert_eq(same_origin_router_path_native("/docs/intro"), Some("/docs/intro"))
  assert_eq(same_origin_router_path_native("#section"), None)
  assert_eq(same_origin_router_path_native("//evil.com"), None)
  assert_eq(same_origin_router_path_native("/\\evil.com"), None)
  assert_eq(same_origin_router_path_native(" \tjavascript:alert(1)"), None)
  assert_eq(strip_url_hash_native("/a/b?x=1#sec"), "/a/b?x=1")
}
