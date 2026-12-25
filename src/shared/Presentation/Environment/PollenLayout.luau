-- World-space CFrame (12 floats), emitter volume (3 floats), and template number.
local Encoding = game:GetService("EncodingService")
local Layout = {Stride = 61, Tag = "MeadowPollenCell"}

function Layout.encode(records)
	local data = buffer.create(#records * Layout.Stride)
	for i, record in records do
		local start = (i - 1) * Layout.Stride
		local part = record.host
		local fields = {part.CFrame:GetComponents()}
		table.insert(fields, part.Size.X)
		table.insert(fields, part.Size.Y)
		table.insert(fields, part.Size.Z)
		for j, value in fields do
			buffer.writef32(data, start + (j - 1) * 4, value)
		end
		buffer.writeu8(data, start + 60, record.template)
	end
	return buffer.tostring(Encoding:Base64Encode(Encoding:CompressBuffer(data, Enum.CompressionAlgorithm.Zstd, 3)))
end

function Layout.decode(encoded)
	local data = Encoding:DecompressBuffer(Encoding:Base64Decode(buffer.fromstring(encoded)), Enum.CompressionAlgorithm.Zstd)
	assert(buffer.len(data) % Layout.Stride == 0, "Invalid pollen cell length")
	return data
end

function Layout.position(data, start)
	return Vector3.new(buffer.readf32(data,start),buffer.readf32(data,start+4),buffer.readf32(data,start+8))
end

function Layout.configure(host, data, start)
	host.CFrame = CFrame.new(
		buffer.readf32(data,start), buffer.readf32(data,start+4), buffer.readf32(data,start+8),
		buffer.readf32(data,start+12), buffer.readf32(data,start+16), buffer.readf32(data,start+20),
		buffer.readf32(data,start+24), buffer.readf32(data,start+28), buffer.readf32(data,start+32),
		buffer.readf32(data,start+36), buffer.readf32(data,start+40), buffer.readf32(data,start+44)
	)
	host.Size = Vector3.new(buffer.readf32(data,start+48), buffer.readf32(data,start+52), buffer.readf32(data,start+56))
end

return table.freeze(Layout)
