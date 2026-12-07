enum Networks {
    case mainnet
    case previewnet
    case testnet
}


extension Networks {
    static func GetNetworkFromString(from network: String) -> Networks {
        switch network {
            case "mainnet":
            .mainnet
            case "previewnet":
            .previewnet
            default:
            .testnet
        }
    }
}
