// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation

struct ModelList: Decodable {
    let data: [Model]
}

struct Model: Decodable, Hashable, Identifiable {
    enum State: String {
        case loaded
        case loading
        case unloaded
        case failed
    }

    struct Status: Decodable, Hashable {
        let value: String
        let failed: Bool?
    }

    struct Architecture: Decodable, Hashable {
        let inputs: [String]?

        enum CodingKeys: String, CodingKey {
            case inputs = "input_modalities"
        }
    }

    // only there while the model is loaded.
    struct Meta: Decodable, Hashable {
        let context: Int?

        enum CodingKeys: String, CodingKey {
            case context = "n_ctx"
        }
    }

    let id: String
    let tags: [String]?
    let status: Status?
    let architecture: Architecture?
    let meta: Meta?

    var seesPictures: Bool {
        architecture?.inputs?.contains("image") == true
    }

    // a server started with a single model doesn't report a status, it just has it loaded.
    // a sleeping model has to load again, so it counts as unloaded.
    var state: State {
        guard let status else {
            return .loaded
        }
        if status.failed == true {
            return .failed
        }
        return State(rawValue: status.value) ?? .unloaded
    }
}
