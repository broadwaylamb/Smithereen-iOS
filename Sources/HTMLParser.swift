// Smithereen for iOS
// Copyright © 2026 Sergej Jaskiewicz
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import libxml2

// XMLParser from Foundation doesn't handle HTML entities, so we use our own libxml2
// wrapper.

protocol HTMLParserDelegate: AnyObject {
    func startElement(_ tagName: String, attributes: [String : String])
    func endElement(_ tagName: String)
    func foundCharacters(_ text: String)
}

struct HTMLParser {
    func parse(_ html: String, delegate: any HTMLParserDelegate) {
        guard let context = htmlNewParserCtxt() else {
            fatalError("Could not allocate HTML parser context")
        }
        defer {
            context.pointee.sax = nil
            htmlFreeParserCtxt(context)
        }
        context.pointee.userData = Unmanaged
            .passUnretained(delegate as AnyObject)
            .toOpaque()

        var handler = xmlSAXHandler()

        handler.startElement = { ctx, name, attrs in
            guard let ctx, let name else { return }

            var attributes = [String : String]()
            if var attrs = attrs {
                while let attr = attrs.pointee {
                    guard let value = attrs.advanced(by: 1).pointee else { break }
                    attributes[String(cString: attr)] = String(cString: value)
                    attrs = attrs.advanced(by: 2)
                }
            }

            delegateFromCtx(ctx)
                .startElement(String(cString: name), attributes: attributes)
        }

        handler.endElement = { ctx, name in
            guard let ctx, let name else { return }
            delegateFromCtx(ctx).endElement(String(cString: name))
        }

        handler.characters = { ctx, characters, len in
            guard let ctx, let characters else { return }
            let buffer = UnsafeBufferPointer(start: characters, count: Int(len))
            delegateFromCtx(ctx).foundCharacters(String(decoding: buffer, as: UTF8.self))
        }

        html.withCString { cString in
            withUnsafeMutablePointer(to: &handler) { handlerPtr in
                context.pointee.sax = handlerPtr

                _ = htmlCtxtReadDoc(context, cString, nil, nil, 0)
            }
        }
    }
}

private func delegateFromCtx(
    _ context: UnsafeMutableRawPointer
) -> any HTMLParserDelegate {
    Unmanaged<AnyObject>.fromOpaque(context).takeUnretainedValue() as! HTMLParserDelegate
}
