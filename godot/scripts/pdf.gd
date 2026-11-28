extends RefCounted
## Fabrique un PDF d'une page (A4 paysage) contenant une image JPEG.
## Pas besoin de bibliothèque : le format PDF accepte le JPEG tel quel.


static func image_to_pdf(img: Image, path: String) -> Error:
	var rgb := img.duplicate() as Image
	if rgb.get_format() != Image.FORMAT_RGB8:
		rgb.convert(Image.FORMAT_RGB8)
	var jpg := rgb.save_jpg_to_buffer(0.93)
	var w := rgb.get_width()
	var h := rgb.get_height()
	var page_w := 842.0
	var page_h := page_w * h / w

	var out := PackedByteArray()
	var offsets: Array[int] = []
	out.append_array("%PDF-1.4\n%âãÏÓ\n".to_utf8_buffer())

	var objs := [
		"<< /Type /Catalog /Pages 2 0 R >>",
		"<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
		"<< /Type /Page /Parent 2 0 R /MediaBox [0 0 %.2f %.2f] /Resources << /XObject << /Im0 4 0 R >> >> /Contents 5 0 R >>" % [page_w, page_h],
	]
	for i in range(objs.size()):
		offsets.append(out.size())
		out.append_array(("%d 0 obj\n%s\nendobj\n" % [i + 1, objs[i]]).to_utf8_buffer())

	offsets.append(out.size())
	out.append_array(("4 0 obj\n<< /Type /XObject /Subtype /Image /Width %d /Height %d /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length %d >>\nstream\n" % [w, h, jpg.size()]).to_utf8_buffer())
	out.append_array(jpg)
	out.append_array("\nendstream\nendobj\n".to_utf8_buffer())

	var content := "q %.2f 0 0 %.2f 0 0 cm /Im0 Do Q" % [page_w, page_h]
	offsets.append(out.size())
	out.append_array(("5 0 obj\n<< /Length %d >>\nstream\n%s\nendstream\nendobj\n" % [content.length(), content]).to_utf8_buffer())

	var xref := out.size()
	var tail := "xref\n0 %d\n0000000000 65535 f \n" % (offsets.size() + 1)
	for o in offsets:
		tail += "%010d 00000 n \n" % o
	tail += "trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n" % [offsets.size() + 1, xref]
	out.append_array(tail.to_utf8_buffer())

	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_buffer(out)
	f.close()
	return OK
