import Swifter
import Foundation

class LocalWebServer {
    let server = HttpServer()

    func start() {
        
        server.middleware.append { request in
            print("🌐 Получен запрос: \(request.method) \(request.path)")
            return nil // продолжить обработку
        }

       

        server["/webRTS.html"] = { _ in
            guard let htmlPath = Bundle.main.path(forResource: "webRTS", ofType: "html"),
                  let htmlString = try? String(contentsOfFile: htmlPath)else {
                print("❌ Failed to load webRTS.html")
                return  HttpResponse.notFound
            }
            return HttpResponse.ok(.html(htmlString))
        }

        do {
            try server.start(8090)
            let localIPAddress = getLocalIPAddress() ?? "-"
            print("✅ Web server started on http://\(localIPAddress):8090/webRTS.html")
        } catch {
            print("❌ Failed to start server: \(error)")
        }
    }

    func stop() {
        server.stop()
    }
}


import Network

func getLocalIPAddress() -> String? {
    var address: String?

    var ifaddr: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&ifaddr) == 0 else { return nil }
    guard let firstAddr = ifaddr else { return nil }

    for ptr in sequence(first: firstAddr, next: { $0.pointee.ifa_next }) {
        let interface = ptr.pointee
        let addrFamily = interface.ifa_addr.pointee.sa_family

        if addrFamily == UInt8(AF_INET),
           let name = String(validatingUTF8: interface.ifa_name),
           name == "en0" {
            var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            getnameinfo(interface.ifa_addr, socklen_t(interface.ifa_addr.pointee.sa_len),
                        &hostname, socklen_t(hostname.count),
                        nil, socklen_t(0), NI_NUMERICHOST)
            address = String(cString: hostname)
        }
    }

    freeifaddrs(ifaddr)
    return address
}
