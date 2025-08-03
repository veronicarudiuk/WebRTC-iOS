//
//  SignalClient.swift
//  WebRTC
//
//  Created by Stasel on 20/05/2018.
//  Copyright © 2018 Stasel. All rights reserved.
//

import Foundation
import WebRTC

protocol SignalClientDelegate: AnyObject {
    func signalClientDidConnect(_ signalClient: SignalingClient)
    func signalClientDidDisconnect(_ signalClient: SignalingClient)
    func signalClient(_ signalClient: SignalingClient, didReceiveRemoteSdp sdp: RTCSessionDescription)
    func signalClient(_ signalClient: SignalingClient, didReceiveCandidate candidate: RTCIceCandidate)
}

final class SignalingClient {
    
    private let encoder = JSONEncoder()
    private let webSocket: WebSocketProvider
    weak var delegate: SignalClientDelegate?
    
    init(webSocket: WebSocketProvider) {
        self.webSocket = webSocket
    }
    
    func connect() {
        self.webSocket.delegate = self
        self.webSocket.connect()
    }
    
    // Отправка SDP (offer/answer)
    func send(sdp rtcSdp: RTCSessionDescription) {
        let json: [String: Any] = [
            "type": rtcSdp.type == .offer ? "offer" : "answer",
            "sdp": rtcSdp.sdp
        ]
        if let data = try? JSONSerialization.data(withJSONObject: json) {
            self.webSocket.send(data: data)
        }
    }
    
    // Отправка ICE-кандидата
    func send(candidate rtcIceCandidate: RTCIceCandidate) {
        let json: [String: Any] = [
            "type": "candidate",
            "candidate": [
                "candidate": rtcIceCandidate.sdp,
                "sdpMid": rtcIceCandidate.sdpMid ?? "",
                "sdpMLineIndex": rtcIceCandidate.sdpMLineIndex
            ]
        ]
        if let data = try? JSONSerialization.data(withJSONObject: json) {
            self.webSocket.send(data: data)
        }
    }
}

extension SignalingClient: WebSocketProviderDelegate {
    func webSocketDidConnect(_ webSocket: WebSocketProvider) {
        self.delegate?.signalClientDidConnect(self)
    }
    
    func webSocketDidDisconnect(_ webSocket: WebSocketProvider) {
        self.delegate?.signalClientDidDisconnect(self)
        
        // Автопереподключение каждые 2 секунды
        DispatchQueue.global().asyncAfter(deadline: .now() + 2) {
            debugPrint("Trying to reconnect to signaling server...")
            self.webSocket.connect()
        }
    }
    
    func webSocket(_ webSocket: WebSocketProvider, didReceiveData data: Data) {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = json["type"] as? String else { return }

        switch type {
        case "answer", "offer":
            if let sdp = json["sdp"] as? String {
                let description = RTCSessionDescription(
                    type: type == "offer" ? .offer : .answer,
                    sdp: sdp
                )
                self.delegate?.signalClient(self, didReceiveRemoteSdp: description)
            }

        case "candidate":
            if let cand = json["candidate"] as? [String: Any],
               let sdp = cand["candidate"] as? String,
               let sdpMid = cand["sdpMid"] as? String,
               let index = cand["sdpMLineIndex"] as? Int32 {

                // ✅ Добавляем проверку ICE-кандидатов
                if sdpMid.isEmpty {
                    print("⚠️ Skip ICE: sdpMid is empty")
                    return
                }

                // Пример: пропускаем TCP-кандидаты (если они не нужны)
                if sdp.contains("tcp") {
                    print("⚠️ Skip ICE: TCP candidate ignored →", sdp)
                    return
                }

                // Пример: оставляем только host или srflx
                if !(sdp.contains("typ host") || sdp.contains("typ srflx")) {
                    print("⚠️ Skip ICE: not host/srflx →", sdp)
                    return
                }

                let candidate = RTCIceCandidate(
                    sdp: sdp,
                    sdpMLineIndex: index,
                    sdpMid: sdpMid
                )
                self.delegate?.signalClient(self, didReceiveCandidate: candidate)
            }

        default:
            print("⚠️ Unknown message type:", type)
        }
    }
}
////
////  SignalClient.swift
////  WebRTC
////
////  Created by Stasel on 20/05/2018.
////  Copyright © 2018 Stasel. All rights reserved.
////
//
//import Foundation
//import WebRTC
//
//protocol SignalClientDelegate: AnyObject {
//    func signalClientDidConnect(_ signalClient: SignalingClient)
//    func signalClientDidDisconnect(_ signalClient: SignalingClient)
//    func signalClient(_ signalClient: SignalingClient, didReceiveRemoteSdp sdp: RTCSessionDescription)
//    func signalClient(_ signalClient: SignalingClient, didReceiveCandidate candidate: RTCIceCandidate)
//}
//
//final class SignalingClient {
//    
//    private let decoder = JSONDecoder()
//    private let encoder = JSONEncoder()
//    private let webSocket: WebSocketProvider
//    weak var delegate: SignalClientDelegate?
//    
//    init(webSocket: WebSocketProvider) {
//        self.webSocket = webSocket
//    }
//    
//    func connect() {
//        self.webSocket.delegate = self
//        self.webSocket.connect()
//    }
//    
////    func send(sdp rtcSdp: RTCSessionDescription) {
////        let message = Message.sdp(SessionDescription(from: rtcSdp))
////        do {
////            let dataMessage = try self.encoder.encode(message)
////            
////            self.webSocket.send(data: dataMessage)
////        }
////        catch {
////            debugPrint("Warning: Could not encode sdp: \(error)")
////        }
////    }
//    func send(sdp rtcSdp: RTCSessionDescription) {
//        let json: [String: Any] = [
//            "type": rtcSdp.type == .offer ? "offer" : "answer",
//            "sdp": rtcSdp.sdp
//        ]
//        if let data = try? JSONSerialization.data(withJSONObject: json) {
//            self.webSocket.send(data: data)
//        }
//    }
//    
////    func send(candidate rtcIceCandidate: RTCIceCandidate) {
////        let message = Message.candidate(IceCandidate(from: rtcIceCandidate))
////        do {
////            let dataMessage = try self.encoder.encode(message)
////            self.webSocket.send(data: dataMessage)
////        }
////        catch {
////            debugPrint("Warning: Could not encode candidate: \(error)")
////        }
////    }
//    func send(candidate rtcIceCandidate: RTCIceCandidate) {
//        let json: [String: Any] = [
//            "type": "candidate",
//            "candidate": [
//                "candidate": rtcIceCandidate.sdp,
//                "sdpMid": rtcIceCandidate.sdpMid ?? "",
//                "sdpMLineIndex": rtcIceCandidate.sdpMLineIndex
//            ]
//        ]
//        if let data = try? JSONSerialization.data(withJSONObject: json) {
//            self.webSocket.send(data: data)
//        }
//    }
//}
//
//
//extension SignalingClient: WebSocketProviderDelegate {
//    func webSocketDidConnect(_ webSocket: WebSocketProvider) {
//        self.delegate?.signalClientDidConnect(self)
//    }
//    
//    func webSocketDidDisconnect(_ webSocket: WebSocketProvider) {
//        self.delegate?.signalClientDidDisconnect(self)
//        
//        // try to reconnect every two seconds
//        DispatchQueue.global().asyncAfter(deadline: .now() + 2) {
//            debugPrint("Trying to reconnect to signaling server...")
//            self.webSocket.connect()
//        }
//    }
//    
////    func webSocket(_ webSocket: WebSocketProvider, didReceiveData data: Data) {
////        let message: Message
////        do {
////            message = try self.decoder.decode(Message.self, from: data)
////        }
////        catch {
////            debugPrint("Warning: Could not decode incoming message: \(error)")
////            return
////        }
////        
////        switch message {
////        case .candidate(let iceCandidate):
////            self.delegate?.signalClient(self, didReceiveCandidate: iceCandidate.rtcIceCandidate)
////        case .sdp(let sessionDescription):
////            self.delegate?.signalClient(self, didReceiveRemoteSdp: sessionDescription.rtcSessionDescription)
////        }
////
////    }
//    
//    func webSocket(_ webSocket: WebSocketProvider, didReceiveData data: Data) {
//        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
//              let type = json["type"] as? String else { return }
//
//        switch type {
//        case "answer", "offer":
//            if let sdp = json["sdp"] as? String {
//                let description = RTCSessionDescription(type: type == "offer" ? .offer : .answer, sdp: sdp)
//                self.delegate?.signalClient(self, didReceiveRemoteSdp: description)
//            }
//
//        case "candidate":
//            if let cand = json["candidate"] as? [String: Any],
//               let sdp = cand["candidate"] as? String,
//               let sdpMid = cand["sdpMid"] as? String,
//               let index = cand["sdpMLineIndex"] as? Int32 {
//                let candidate = RTCIceCandidate(sdp: sdp, sdpMLineIndex: index, sdpMid: sdpMid)
//                self.delegate?.signalClient(self, didReceiveCandidate: candidate)
//            }
//
//        default:
//            print("⚠️ Unknown message type:", type)
//        }
//    }
//}
