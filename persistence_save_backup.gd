extends RefCounted
## A copy of the latest committed bytes, bound to its canonical slot.
const Authorization = preload("res://persistence_authorization.gd")
const Evidence = preload("res://persistence_evidence.gd")
const Layout = preload("res://persistence_save_layout.gd")

const SUFFIX := ".verified.bak"
const STAGING := ".verified.tmp"
const MAX_IMAGE_BYTES := Evidence.MAX_FILE_BYTES + 384

static func scope(paths: PackedStringArray) -> PackedStringArray:
 var layout := Layout.directories()
 var result := PackedStringArray()
 for path in paths:
  if not Layout.deletion_metadata(path, layout).is_empty():
   result.append(path + SUFFIX)
   result.append(path + STAGING)
 return result

static func has_copy(path: String) -> bool:
 return not scope(PackedStringArray([path])).is_empty() and FileAccess.file_exists(path + SUFFIX)

static func encode(path: String, bytes: PackedByteArray) -> PackedByteArray:
 var header := (path + "\n" + Evidence.digest(bytes) + "\n").to_utf8_buffer()
 header.append_array(bytes)
 return header

static func read(path: String) -> Dictionary:
 if not has_copy(path):
  return {}
 var root := Authorization._root()
 var target := path + SUFFIX
 if root.error != OK or Authorization._resolve_paths(PackedStringArray([target]), root.path, root.directory).is_empty():
  return {}
 var parent := DirAccess.open(path.get_base_dir())
 if parent == null:
  return {}
 parent.include_hidden = true
 if not parent.get_files().has(target.get_file()):
  return {}
 var file := FileAccess.open(target, FileAccess.READ)
 if file == null or file.get_length() > MAX_IMAGE_BYTES:
  return {}
 var length := file.get_length()
 var owner := file.get_line()
 var digest := file.get_line()
 var remaining := length - file.get_position()
 if owner != path or digest.length() != 64 or remaining <= 0 or remaining > Evidence.MAX_FILE_BYTES:
  return {}
 var bytes := file.get_buffer(remaining)
 if bytes.size() != remaining or file.get_error() != OK or file.get_length() != length or Evidence.digest(bytes) != digest:
  return {}
 return {"bytes": bytes, "digest": digest}
