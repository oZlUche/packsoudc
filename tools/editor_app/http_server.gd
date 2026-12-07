## 468：独立编辑器的后台 —— 只听本机 127.0.0.1 的极简 HTTP 服务（一问一答，答完就断）。
## 不写 class_name：后台起来时全局类缓存可能还没修好，这一层不能依赖它。
## [member handler] 收到 (method, path, query, headers, body) 返回 {status, type, body: PackedByteArray}
extends Node

## 一个请求最多收多大（贴进来的截图 base64 之后几 MB）
const MAX_BODY := 64 * 1024 * 1024
## 连上了却一直不说话的连接（浏览器的预连接）多久丢掉
const IDLE_SECONDS := 30.0

var handler: Callable
var port := 0
var _server := TCPServer.new()
var _conns: Array[Dictionary] = []


func listen(p: int) -> Error:
	var err := _server.listen(p, "127.0.0.1")
	if err == OK:
		port = p
	return err


func stop() -> void:
	for c in _conns:
		(c["peer"] as StreamPeerTCP).disconnect_from_host()
	_conns.clear()
	_server.stop()


func _process(delta: float) -> void:
	while _server.is_connection_available():
		_conns.append({"peer": _server.take_connection(), "buf": PackedByteArray(), "head": -1, "age": 0.0})
	for c in _conns.duplicate():
		var peer: StreamPeerTCP = c["peer"]
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			_conns.erase(c)
			continue
		var n := peer.get_available_bytes()
		if n > 0:
			var got := peer.get_partial_data(n)
			if int(got[0]) == OK:
				var buf: PackedByteArray = c["buf"]     # 打包数组是值类型：取出来改完要放回去
				buf.append_array(got[1])
				c["buf"] = buf
				c["age"] = 0.0
		var req := _parse(c)
		if req.is_empty():
			c["age"] = float(c["age"]) + delta
			if float(c["age"]) > IDLE_SECONDS or (c["buf"] as PackedByteArray).size() > MAX_BODY:
				peer.disconnect_from_host()
				_conns.erase(c)
			continue
		_conns.erase(c)
		var resp: Dictionary = handler.call(req["method"], req["path"], req["query"], req["headers"], req["body"])
		peer.set_no_delay(true)
		peer.put_data(_response(resp))
		peer.disconnect_from_host()


## 收齐了返回 {method, path, query, headers, body}；没收齐返回空
func _parse(c: Dictionary) -> Dictionary:
	var buf: PackedByteArray = c["buf"]
	var head := int(c["head"])
	if head < 0:
		for i in range(maxi(0, buf.size() - 3)):
			if buf[i] == 13 and buf[i + 1] == 10 and buf[i + 2] == 13 and buf[i + 3] == 10:
				head = i
				break
		if head < 0:
			return {}
		c["head"] = head
	var lines := buf.slice(0, head).get_string_from_utf8().split("\r\n")
	var first := lines[0].split(" ")
	if first.size() < 2:
		return {"method": "BAD", "path": "/", "query": {}, "headers": {}, "body": PackedByteArray()}
	var headers := {}
	for i in range(1, lines.size()):
		var at := lines[i].find(":")
		if at > 0:
			headers[lines[i].left(at).strip_edges().to_lower()] = lines[i].substr(at + 1).strip_edges()
	var length := int(headers.get("content-length", "0"))
	if buf.size() - head - 4 < length:
		return {}
	var target := first[1]
	var query := {}
	var q := target.find("?")
	if q >= 0:
		for pair in target.substr(q + 1).split("&", false):
			var eq := pair.find("=")
			if eq > 0:
				query[pair.left(eq).uri_decode()] = pair.substr(eq + 1).uri_decode()
			else:
				query[pair.uri_decode()] = ""
		target = target.left(q)
	return {"method": first[0], "path": target.uri_decode(), "query": query, "headers": headers,
		"body": buf.slice(head + 4, head + 4 + length)}


const REASONS := {200: "OK", 204: "No Content", 400: "Bad Request", 403: "Forbidden", 404: "Not Found", 405: "Method Not Allowed", 500: "Internal Server Error"}


func _response(resp: Dictionary) -> PackedByteArray:
	var status := int(resp.get("status", 200))
	var body: PackedByteArray = resp.get("body", PackedByteArray())
	var head := "HTTP/1.1 %d %s\r\nContent-Type: %s\r\nContent-Length: %d\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n" % [
		status, REASONS.get(status, "OK"), String(resp.get("type", "application/json; charset=utf-8")), body.size()]
	var out := head.to_utf8_buffer()
	out.append_array(body)
	return out
