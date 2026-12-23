variable "provider_credentials" {
  type = object({
    name                 = string
    region               = string
    iam_role_to_assume   = string
    iam_role_external_id = string
  })
  nullable    = false
  description = "How to reach the cluster's AWS account. iam_role_to_assume is the full ARN of the role, and iam_role_external_id is the external ID (a UUID) that it requires, both set up with setup-role.sh from https://github.com/GlueOps/aws-customer-access. The external ID is not a secret. name is the provider name registered in AutoGlue."

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:iam::[0-9]{12}:role/.+$", var.provider_credentials.iam_role_to_assume))
    error_message = "provider_credentials.iam_role_to_assume must be a full role ARN, for example: arn:aws:iam::111122223333:role/glueops-captain-role."
  }

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$", var.provider_credentials.iam_role_external_id))
    error_message = "provider_credentials.iam_role_external_id must be a UUID with no spaces. If the role already exists, it is in the role's trust policy under sts:ExternalId."
  }
}

variable "region" {
  type        = string
  description = "AWS region to deploy resources in"
  default     = "us-west-2"
}

variable "gluekube_docker_image" {
  type        = string
  description = "Docker image for GlueKube"
  default     = "ghcr.io/glueops/gluekube"
}

variable "gluekube_docker_tag" {
  type        = string
  description = "Docker tag for GlueKube"
  default     = "v1.34.11-gluekube.9"
}

variable "vpc_cidr_block" {
  type        = string
  description = "The CIDR block for the VPC"
  validation {
    condition     = can(cidrnetmask(var.vpc_cidr_block))
    error_message = "vpc_cidr_block must be a valid IPv4 CIDR block, for example: 10.0.0.0/16."
  }
}

variable "azs" {
  type        = list(string)
  description = "List of availability zones for subnet distribution"
  validation {
    condition     = length(var.azs) > 0
    error_message = "At least one availability zone must be specified."
  }
}

variable "enable_nat_gateway" {
  type        = bool
  description = "Whether to enable NAT Gateway"
  default     = true
}

variable "enable_vpc_endpoints" {
  type        = bool
  description = "Whether to create the VPC endpoints (e.g. the S3 gateway endpoint)."
  default     = true
}

variable "ami_id" {
  type        = string
  description = "AMI ID to pin for the bastion and every node pool that does not set its own image. Empty (default) uses the latest Canonical Ubuntu Server 24.04 amd64 AMI in the region. Changing it never replaces existing instances; only new instances use it."
  default     = ""
  nullable    = false
}

variable "bastion" {
  description = "Bastion configuration. image pins the bastion's AMI; empty (default) uses ami_id or the latest Canonical Ubuntu Server 24.04 AMI. Changing it never replaces an existing bastion."
  type = object({
    instance_type = string
    image         = optional(string, "")
    create        = optional(bool, true)
  })
}

variable "autoglue" {
  description = "Configuration for the AutoGlue platform integration, including cluster naming, credentials, and Route53 DNS settings."
  type = object({
    autoglue_cluster_name = string

    credentials = object({
      autoglue_key        = string
      autoglue_org_secret = string
      base_url            = string
    })

    route_53_config = object({
      aws_region    = string
      domain_name   = string
      zone_id       = string
      credential_id = string
    })
  })
}

variable "node_pools" {
  type = list(object({
    name                   = string
    image                  = optional(string, "")
    node_count             = number
    instance_type          = string
    storage_size_gb        = optional(number, 30)
    role                   = string
    subnet                 = optional(string, "private")
    kubernetes_labels      = optional(map(string), {})
    kubernetes_annotations = optional(map(string), {})
    kubernetes_taints = list(object({
      key    = string
      value  = string
      effect = string
    }))
    attached = optional(bool, true)
  }))

  description = "List of node pools to create. image pins a pool's AMI; empty (default) uses ami_id or the latest Canonical Ubuntu Server 24.04 AMI. Changing it never replaces existing nodes; only new nodes use it."

  validation {
    condition     = length([for np in var.node_pools : np if np.role == "master" && np.attached]) > 0
    error_message = "At least one node pool must have role = 'master' and attached = true."
  }


  validation {
    condition     = alltrue([for np in var.node_pools : contains(["public", "private", "intra"], np.subnet)])
    error_message = "subnet must be one of: public, private, or intra."
  }
}
variable "peering_configs" {
  description = "A list of maps containing VPC peering configuration details"
  type = list(object({
    vpc_peering_connection_id = string
    destination_cidr_block    = string
    include_intra_routes      = optional(bool, false)
  }))
  default = []
}


variable "cluster_metadata" {
  type = object({
    calico_network_calico_cidr = string
    network_service_cidr       = string
    cloud                      = string
    cloud_vars                 = optional(map(string), {}) # Holds the cloud-specific overrides
  })
  description = <<-EOT
    Structured cluster metadata passed through to the autoglue-metadata module. All fields are required unless noted:
      - calico_network_calico_cidr: CIDR block for the Calico pod network (e.g. "10.244.0.0/16").
      - network_service_cidr:       CIDR block for Kubernetes services (e.g. "10.96.0.0/12").
      - cloud:                      Target cloud provider. One of: "aws", "proxmox", "hetzner".
      - cloud_vars:                 Optional map of cloud-specific overrides. When cloud is "proxmox",
                                    "calico_node_address_autodetection_v4" is required.
  EOT
}