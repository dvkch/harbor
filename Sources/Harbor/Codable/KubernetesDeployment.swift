//
//  KubernetesDeployment.swift
//
//
//  Created by syan on 23/01/2024.
//

struct KubernetesDeployment: Decodable {
    struct Metadata: Decodable {
        let labels: [String: String]?
        let name: String
        let namespace: String
        let uid: String

        private enum CodingKeys: String, CodingKey {
            case labels     = "labels"
            case name       = "name"
            case namespace  = "namespace"
            case uid        = "uid"
        }
    }
    let metadata: Metadata
    
    struct Spec: Decodable {
        struct Template: Decodable {
            struct Spec: Decodable {
                struct Container: Decodable {
                    struct Env: Decodable {
                        let name: String
                        let value: String?
                        
                        private enum CodingKeys: String, CodingKey {
                            case name   = "name"
                            case value  = "value"
                        }
                    }
                    let env: [Env]?
                    let image: String

                    private enum CodingKeys: String, CodingKey {
                        case env    = "env"
                        case image  = "image"
                    }
                }
                let containers: [Container]

                private enum CodingKeys: String, CodingKey {
                    case containers = "containers"
                }
            }
            let spec: Spec

            private enum CodingKeys: String, CodingKey {
                case spec = "spec"
            }
        }
        let template: Template
        
        private enum CodingKeys: String, CodingKey {
            case template = "template"
        }
    }
    let spec: Spec

    struct Status: Decodable {
        let readyReplicas: Int?

        private enum CodingKeys: String, CodingKey {
            case readyReplicas = "readyReplicas"
        }
    }
    let status: Status
    
    private enum CodingKeys: String, CodingKey {
        case metadata   = "metadata"
        case spec       = "spec"
        case status     = "status"
    }
}

extension KubernetesDeployment: Serviceable {
    var serviceDisplayName: String {
        return (
            metadata.labels?["app"] ??
            metadata.labels?["app.kubernetes.io/instance"] ??
            metadata.labels?["io.kubernetes.pod.name"] ??
            metadata.uid
        )
    }
    
    var serviceName: String {
        return "deployment/" + metadata.name
    }
    
    var serviceNamespace: String {
        return metadata.namespace
    }
    
    var serviceCapabilities: [ServiceCapability] {
        return serviceName.serviceCapabilities
    }
}

extension KubernetesDeployment: Inspectable {
    var inspectableImage: String {
        return self.spec.template.spec.containers.first!.image
    }
    
    var inspectableEnv: [(String, String)] {
        return self.spec.template.spec.containers.first?.env?.map { ($0.name, $0.value ?? "") } ?? []
    }
}
