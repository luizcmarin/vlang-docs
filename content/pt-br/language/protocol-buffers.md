+++
title = "Protocol Buffers"
source = "docs.md#protocol-buffers"
translation_of_hash = "3d60dced2532f8ce"
+++

# Protocol Buffers {#protocol-buffers}

O V traz o `encoding.protobuf`, o formato binário do Protocol Buffers escrito em V puro. Ele não
depende de C e não precisa do `protoc` na hora do build.

O caminho normal é a ferramenta `v pbgen`, que lê um arquivo `.proto` e gera as structs das
mensagens, as funções de codificação e as declarações dos serviços gRPC:

```sh
v pbgen -m kv -o kv/codec.v kv.proto
```

```v ignore
pub struct GetRequest {
pub mut:
	// key is `string key = 1`.
	key string
}

pub fn (msg GetRequest) encode() ![]u8 {
	return msg.encode_with(protobuf.EncodeOpts{})
}

pub fn decode_get_request(data []u8) !GetRequest {
	return decode_get_request_with(data, protobuf.DecodeOpts{})
}
```

Só o proto3 é suportado. O `v help pbgen` explica as opções, e o
`vlib/encoding/protobuf/README.md` explica o runtime, a correspondência de tipos e o formato do
código gerado.
