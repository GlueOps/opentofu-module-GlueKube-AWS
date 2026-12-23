# opentofu-module-GlueKube-AWS

OpenTofu/Terraform module for deploying GlueKube clusters on AWS.

## Overview

This module creates a complete GlueKube Kubernetes cluster infrastructure on AWS, including:
- VPC with public, private, and intra subnets automatically distributed across availability zones
- Automatic CIDR block subdivision for optimal subnet allocation
- NAT gateways (one per AZ) for high availability
- EC2 instances distributed across multiple AZs
- Bastion server for secure access
- Security groups with appropriate firewall rules
- Integration with AutoGlue for cluster management
- Route53 DNS configuration

## Structure

The module follows the same pattern as the HetznerCloud module:

- `provider.tf` - Provider configuration for AWS and AutoGlue
- `variables.tf` - Input variables
- `network.tf` - VPC module configuration with automatic subnet CIDR calculation
- `ami.tf` - The single Ubuntu AMI lookup shared by the bastion and node pools
- `bastion.tf` - Bastion server configuration
- `cluster.tf` - AutoGlue cluster and domain configuration
- `node_pool.tf` - Node pool module invocation
- `output.tf` - Output values
- `modules/gluekube/` - Reusable module for creating node pools
  - `node.tf` - EC2 instances distributed across AZs and security groups
  - `node_pool.tf` - AutoGlue node pool, labels, and taints
  - `variables.tf` - Module variables
  - `output.tf` - Module outputs
- `tests/` - `tofu test` suite for AMI selection (all providers mocked, no credentials needed: `tofu init && tofu test`)

## Usage

```hcl
module "captain" {
  source                = "git::https://github.com/GlueOps/opentofu-module-GlueKube-AWS.git?ref=v0.7.1" # x-release-please-version
  gluekube_docker_image = "ghcr.io/glueops/gluekube"
  gluekube_docker_tag   = "v1.34.11-gluekube.9"
  vpc_cidr_block        = "10.16.0.0/16"
  azs                   = ["us-west-2a", "us-west-2b", "us-west-2c"]
  region                = var.provider_credentials.region
  # ami_id              = "ami-..." # optional: pin one AMI for the bastion and all node pools (default: latest Ubuntu Server 24.04)
  enable_nat_gateway    = true # this should create a nat on each az defined above

  cluster_metadata = {
    calico_network_calico_cidr = var.calico_config.calico_network_calico_cidr # from terraform/gluekube/.tfvars
    network_service_cidr       = "192.168.0.0/16"
    cloud                      = "aws"
  }

  provider_credentials = var.provider_credentials
  autoglue = {
    autoglue_cluster_name = var.autoglue_cluster_name

    credentials = {
      autoglue_key        = var.autoglue_key
      autoglue_org_secret = var.autoglue_org_secret
      base_url            = var.autoglue_base_url
    }
    route_53_config = {
      aws_region    = var.route53_region
      domain_name   = var.domain_name
      zone_id       = var.route53_zone_id
      credential_id = var.autoglue_credentials_id
    }
  }
  bastion = {
    instance_type = "t3a.medium"
    create        = true
  }

  node_pools = [
    {
      "instance_type" : "c6a.large",
      "role" : "master",
      "name" : "master-node-pool-1",
      "node_count" : 3,
      "subnet" : "private",
      "kubernetes_labels" : {},
      "kubernetes_taints" : []
    },
    {
      "instance_type" : "c6a.large",
      "role" : "worker",
      "name" : "glueops-platform-node-pool",
      "subnet" : "private",
      "node_count" : 3,

      "kubernetes_labels" : {
        "glueops.dev/role" : "glueops-platform"
      },
      "kubernetes_taints" : [
        {
          key    = "glueops.dev/role"
          value  = "glueops-platform"
          effect = "NoSchedule"
        }
      ]
    },
    {
      "instance_type" : "c6a.large",
      "role" : "worker",
      "name" : "clusterwide-node-pool-4",
      "subnet" : "private",
      "node_count" : 2,

      "kubernetes_labels" : {},
      "kubernetes_taints" : []
    },
    {
      "instance_type" : "c6a.large",
      "role" : "worker",
      "name" : "platform-loadbalancer-node-pool",
      "subnet" : "public",
      "node_count" : 2,

      "kubernetes_labels" : {
        "use-as-loadbalancer" : "platform-traefik",
      },
      "kubernetes_taints" : [
        {
          key    = "dedicated"
          value  = "platform-traefik"
          effect = "NoSchedule"
        }
      ],
    },
    {
      "instance_type" : "c6a.large",
      "role" : "worker",
      "name" : "public-loadbalancer-node-pool",
      "subnet" : "public",
      "node_count" : 2,

      "kubernetes_labels" : {
        "use-as-loadbalancer" : "public-traefik",
      },
      "kubernetes_taints" : [
        {
          key    = "dedicated"
          value  = "public-traefik"
          effect = "NoSchedule"
        }
      ],
    },
    {
      "instance_type" : "c6a.large",
      "role" : "worker",
      "name" : "nginx-loadbalancer-node-pool",
      "subnet" : "public",
      "node_count" : 2,

      "kubernetes_labels" : {
        "use-as-loadbalancer" : "public",
      },
      "kubernetes_taints" : [
        {
          key    = "dedicated"
          value  = "public"
          effect = "NoSchedule"
        }
      ],
    }
  ]
  peering_configs = []
}
```

## AWS access

Log in to AWS with credentials that can assume the role, for example with SSO and `AWS_PROFILE`. The module assumes the role itself, so don't use a profile that is already in the cluster's account.

```hcl
provider_credentials = {
  name                 = "aws"
  region               = "us-west-2"
  iam_role_to_assume   = "arn:aws:iam::111122223333:role/glueops-captain-role"
  iam_role_external_id = "<external ID for this account>"
}
```

### Upgrade from v0.7.1 or older

`provider_credentials` now takes a role and its external ID instead of an access key. From v0.6.0 or newer, the upgrade does not change any AWS resources. From v0.5.0 or older, upgrade to v0.7.1 first with the old key. That can restart the bastion and change its public IP.

Do this one cluster at a time. Between steps 3 and 4, `tofu` does not work for the cluster. The cluster itself keeps running.

1. Create the role with [`setup-role.sh`](https://github.com/GlueOps/aws-customer-access#run-it) and keep the external ID it prints. For GlueOps' own dev and test accounts, use the dev hub's account ID in `--hub-account-id`.
2. Remove the old keys from your shell and any `.env` file, because they override `AWS_PROFILE`. Keep a copy somewhere safe until step 6: AWS never shows a secret key again. Then log in. `aws sts get-caller-identity` must show the hub account from step 1, not the cluster's.
3. In `provider_credentials`, replace `access_key`, `secret_key` and `session_token` with `iam_role_to_assume` and `iam_role_external_id`. Keep your current `name` and `region`, and check that the account ID in the role is this cluster's.

   In a captain repo, `.tfvars` is generated, so make this change in the tenant repo, apply it there, then `git pull` in the captain repo.
4. Update the module's `ref`, and remove `aws_access_key_id` and `aws_secret_access_key` from `route_53_config`. The module doesn't use them.
5. Run `tofu init` and `tofu plan`. If the upgrade changes any resources, stop and find out why before applying.
6. Once an apply has worked, [remove the old user and key](https://github.com/GlueOps/aws-customer-access#remove-the-old-user-and-key).

To roll back before step 6, undo steps 3 and 4.

## AMI selection

The bastion and every node pool share one AMI definition (`ami.tf`): the latest
Canonical **Ubuntu Server** 24.04 (Noble) amd64 image in the provider's region
(owner `099720109477`, name `ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*`).
Ubuntu Pro images are excluded by the name filter and a `platform-details = Linux/UNIX`
filter. No AMI ids are hard-coded, so it works in any region.

| Priority | Bastion | Node pool |
|----------|---------|-----------|
| 1 | `bastion.image` (if non-empty) | pool `image` (if non-empty) |
| 2 | `ami_id` (if non-empty) | `ami_id` (if non-empty) |
| 3 | latest Ubuntu Server 24.04 amd64 | latest Ubuntu Server 24.04 amd64 |

Instances ignore AMI changes (`lifecycle { ignore_changes = [ami] }`): a new Canonical
release, or a changed `ami_id` / `image`, never replaces an existing bastion or node.
Only instances created afterwards (new pools, a larger `node_count`, or a replaced
instance) use the new AMI. To roll existing nodes onto a new AMI, replace them
deliberately (e.g. `tofu apply -replace=...`) one at a time.

- `bastion.image` is honoured (it was previously ignored), so a stale or Pro pin would be
  used the next time the bastion is created. Leave it empty unless you need a specific AMI.
- If you copied the old example pin `ami-04a649374b43dc2a7`, those instances run **Ubuntu Pro**
  today. Removing the pin is safe: existing instances ignore AMI changes, and only new
  instances get the latest Ubuntu Server.
- The default AMI is amd64 (x86_64). To use Graviton/arm64 instance types, pin an arm64
  AMI via that bastion's or pool's `image`.

## Requirements

- OpenTofu or Terraform >= 1.0
- An IAM role in the cluster's AWS account that requires an external ID, created with [`setup-role.sh`](https://github.com/GlueOps/aws-customer-access)
- AWS credentials that can assume that role
- AutoGlue account and credentials

Running the `tests/` suite (`tofu test` with mocked providers) needs OpenTofu >= 1.7.

## Features

- **High Availability**: Resources distributed across configurable availability zones
- **Automatic Subnet Allocation**: CIDR blocks automatically calculated from VPC CIDR for public, private, and intra subnets
- **VPC Module**: Uses official AWS VPC module for best practices
- **NAT Gateways**: One NAT gateway per AZ for fault tolerance
- **Modular Design**: Node pools are created using a reusable module pattern
- **Flexible Configuration**: Support for multiple node pools with different configurations
- **Security**: Properly configured security groups with minimal required access
- **AutoGlue Integration**: Full integration with AutoGlue for cluster lifecycle management
- **Kubernetes Labels and Taints**: Support for custom labels and taints per node pool
- **Validation**: Input validation for CIDR blocks and node pool configurations


<!-- BEGIN_TF_DOCS -->
# opentofu-module-GlueKube-AWS

This opentofu module deploys a Kubernetes cluster on AWS using GlueKube.

```hcl

module "captain" {
  source                = "git::https://github.com/GlueOps/opentofu-module-GlueKube-AWS.git?ref=v0.7.1" # x-release-please-version
  gluekube_docker_image = "ghcr.io/glueops/gluekube"
  gluekube_docker_tag   = "v1.34.11-gluekube.9"

  provider_credentials = var.provider_credentials

  vpc_cidr_block     = "10.0.0.0/16"
  azs                = ["us-west-2a", "us-west-2b", "us-west-2c"]
  region             = var.provider_credentials.region
  # ami_id           = "ami-..." # optional: pin one AMI for the bastion and all node pools (default: latest Ubuntu Server 24.04)
  enable_nat_gateway = true

  cluster_metadata = {
    calico_network_calico_cidr = var.calico_config.calico_network_calico_cidr # from terraform/gluekube/.tfvars
    network_service_cidr       = "192.168.0.0/16"
    cloud                      = "aws"
  }

  bastion = {
    instance_type = "t3.large"
    create        = true # set false to skip the bastion host entirely
  }

  autoglue = {
    autoglue_cluster_name = var.autoglue_cluster_name

    credentials = {
      autoglue_key        = var.autoglue_key
      autoglue_org_secret = var.autoglue_org_secret
      base_url            = var.autoglue_base_url
    }

    route_53_config = {
      aws_region    = var.route53_region
      domain_name   = var.domain_name
      zone_id       = var.route53_zone_id
      credential_id = var.autoglue_credentials_id
    }
  }

  node_pools = [
    {
      "instance_type" : "c6a.large",
      "role" : "master",
      "name" : "master-node-pool-1",
      "node_count" : 3,
      "subnet" : "private",
      "kubernetes_labels" : {},
      "kubernetes_taints" : []
    },
    {
      "instance_type" : "c6a.large",
      "role" : "worker",
      "name" : "glueops-platform-node-pool",
      "subnet" : "private",
      "node_count" : 3,

      "kubernetes_labels" : {
        "glueops.dev/role" : "glueops-platform"
      },
      "kubernetes_taints" : [
        {
          key    = "glueops.dev/role"
          value  = "glueops-platform"
          effect = "NoSchedule"
        }
      ]
    },
    {
      "instance_type" : "c6a.large",
      "role" : "worker",
      "name" : "clusterwide-node-pool-4",
      "subnet" : "private",
      "node_count" : 2,

      "kubernetes_labels" : {},
      "kubernetes_taints" : []
    },
    {
      "instance_type" : "c6a.large",
      "role" : "worker",
      "name" : "platform-loadbalancer-node-pool",
      "subnet" : "public",
      "node_count" : 2,

      "kubernetes_labels" : {
        "use-as-loadbalancer" : "platform-traefik",
      },
      "kubernetes_taints" : [
        {
          key    = "dedicated"
          value  = "platform-traefik"
          effect = "NoSchedule"
        }
      ],
    },
    {
      "instance_type" : "c6a.large",
      "role" : "worker",
      "name" : "public-loadbalancer-node-pool",
      "subnet" : "public",
      "node_count" : 2,

      "kubernetes_labels" : {
        "use-as-loadbalancer" : "public-traefik",
      },
      "kubernetes_taints" : [
        {
          key    = "dedicated"
          value  = "public-traefik"
          effect = "NoSchedule"
        }
      ],
    },
    {
      "instance_type" : "c6a.large",
      "role" : "worker",
      "name" : "nginx-loadbalancer-node-pool",
      "subnet" : "public",
      "node_count" : 2,

      "kubernetes_labels" : {
        "use-as-loadbalancer" : "public",
      },
      "kubernetes_taints" : [
        {
          key    = "dedicated"
          value  = "public"
          effect = "NoSchedule"
        }
      ],
    }
  ]
}
```

## Provider lock files

Provider versions are pinned exactly in `required_providers`. The directories CI runs `tofu init` in (`.`, `examples/test`, `modules/gluekube`) commit a `.terraform.lock.hcl`. On every PR push, `provider-lock.yaml` runs `scripts/lock.sh` and pushes updated lock files back to the PR when a pin changed. Renovate commits carry `[skip ci]`, so on Renovate PRs it runs once a maintainer pushes a commit to start CI. To regenerate locally: `scripts/lock.sh`.

## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_autoglue"></a> [autoglue](#requirement\_autoglue) | 0.10.12 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | 6.75.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_autoglue"></a> [autoglue](#provider\_autoglue) | 0.10.12 |
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.75.0 |

## Modules

| Name | Source | Version |
|------|--------|---------|
| <a name="module_bastion_cloud_init"></a> [bastion\_cloud\_init](#module\_bastion\_cloud\_init) | git::https://github.com/GlueOps/opentofu-module-GlueKube-cloudinit.git | v0.2.0 |
| <a name="module_cluster_metadata"></a> [cluster\_metadata](#module\_cluster\_metadata) | git::https://github.com/GlueOps/opentofu-module-autoglue-metadata.git | v0.0.2 |
| <a name="module_node_pool"></a> [node\_pool](#module\_node\_pool) | ./modules/gluekube | n/a |
| <a name="module_vpc"></a> [vpc](#module\_vpc) | terraform-aws-modules/vpc/aws | ~> 5.0 |
| <a name="module_vpc_endpoints"></a> [vpc\_endpoints](#module\_vpc\_endpoints) | ./modules/vpc-endpoints | n/a |
| <a name="module_vpc_peering_accepter_with_routes"></a> [vpc\_peering\_accepter\_with\_routes](#module\_vpc\_peering\_accepter\_with\_routes) | ./modules/vpc_peering_accepter_with_routes | n/a |

## Resources

| Name | Type |
|------|------|
| autoglue_cluster.cluster | resource |
| autoglue_cluster_bastion.bastion | resource |
| autoglue_cluster_captain_domain.domain | resource |
| autoglue_cluster_control_plane_record_set.ctrl_record | resource |
| autoglue_cluster_node_pools.autoglue_cluster_node_pools | resource |
| autoglue_domain.captain | resource |
| autoglue_record_set.cluster_record | resource |
| autoglue_server.bastion | resource |
| autoglue_ssh_key.bastion | resource |
| [aws_instance.bastion](https://registry.terraform.io/providers/hashicorp/aws/6.75.0/docs/resources/instance) | resource |
| [aws_security_group.bastion](https://registry.terraform.io/providers/hashicorp/aws/6.75.0/docs/resources/security_group) | resource |
| [aws_ami.ubuntu](https://registry.terraform.io/providers/hashicorp/aws/6.75.0/docs/data-sources/ami) | data source |
| [aws_availability_zones.available](https://registry.terraform.io/providers/hashicorp/aws/6.75.0/docs/data-sources/availability_zones) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_ami_id"></a> [ami\_id](#input\_ami\_id) | AMI ID to pin for the bastion and every node pool that does not set its own image. Empty (default) uses the latest Canonical Ubuntu Server 24.04 amd64 AMI in the region. Changing it never replaces existing instances; only new instances use it. | `string` | `""` | no |
| <a name="input_autoglue"></a> [autoglue](#input\_autoglue) | Configuration for the AutoGlue platform integration, including cluster naming, credentials, and Route53 DNS settings. | <pre>object({<br/>    autoglue_cluster_name = string<br/><br/>    credentials = object({<br/>      autoglue_key        = string<br/>      autoglue_org_secret = string<br/>      base_url            = string<br/>    })<br/><br/>    route_53_config = object({<br/>      aws_region    = string<br/>      domain_name   = string<br/>      zone_id       = string<br/>      credential_id = string<br/>    })<br/>  })</pre> | n/a | yes |
| <a name="input_azs"></a> [azs](#input\_azs) | List of availability zones for subnet distribution | `list(string)` | n/a | yes |
| <a name="input_bastion"></a> [bastion](#input\_bastion) | Bastion configuration. image pins the bastion's AMI; empty (default) uses ami\_id or the latest Canonical Ubuntu Server 24.04 AMI. Changing it never replaces an existing bastion. | <pre>object({<br/>    instance_type = string<br/>    image         = optional(string, "")<br/>    create        = optional(bool, true)<br/>  })</pre> | n/a | yes |
| <a name="input_cluster_metadata"></a> [cluster\_metadata](#input\_cluster\_metadata) | Structured cluster metadata passed through to the autoglue-metadata module. All fields are required unless noted:<br/>  - calico\_network\_calico\_cidr: CIDR block for the Calico pod network (e.g. "10.244.0.0/16").<br/>  - network\_service\_cidr:       CIDR block for Kubernetes services (e.g. "10.96.0.0/12").<br/>  - cloud:                      Target cloud provider. One of: "aws", "proxmox", "hetzner".<br/>  - cloud\_vars:                 Optional map of cloud-specific overrides. When cloud is "proxmox",<br/>                                "calico\_node\_address\_autodetection\_v4" is required. | <pre>object({<br/>    calico_network_calico_cidr = string<br/>    network_service_cidr       = string<br/>    cloud                      = string<br/>    cloud_vars                 = optional(map(string), {}) # Holds the cloud-specific overrides<br/>  })</pre> | n/a | yes |
| <a name="input_enable_nat_gateway"></a> [enable\_nat\_gateway](#input\_enable\_nat\_gateway) | Whether to enable NAT Gateway | `bool` | `true` | no |
| <a name="input_enable_vpc_endpoints"></a> [enable\_vpc\_endpoints](#input\_enable\_vpc\_endpoints) | Whether to create the VPC endpoints (e.g. the S3 gateway endpoint). | `bool` | `true` | no |
| <a name="input_gluekube_docker_image"></a> [gluekube\_docker\_image](#input\_gluekube\_docker\_image) | Docker image for GlueKube | `string` | `"ghcr.io/glueops/gluekube"` | no |
| <a name="input_gluekube_docker_tag"></a> [gluekube\_docker\_tag](#input\_gluekube\_docker\_tag) | Docker tag for GlueKube | `string` | `"v1.34.11-gluekube.9"` | no |
| <a name="input_node_pools"></a> [node\_pools](#input\_node\_pools) | List of node pools to create. image pins a pool's AMI; empty (default) uses ami\_id or the latest Canonical Ubuntu Server 24.04 AMI. Changing it never replaces existing nodes; only new nodes use it. | <pre>list(object({<br/>    name                   = string<br/>    image                  = optional(string, "")<br/>    node_count             = number<br/>    instance_type          = string<br/>    storage_size_gb        = optional(number, 30)<br/>    role                   = string<br/>    subnet                 = optional(string, "private")<br/>    kubernetes_labels      = optional(map(string), {})<br/>    kubernetes_annotations = optional(map(string), {})<br/>    kubernetes_taints = list(object({<br/>      key    = string<br/>      value  = string<br/>      effect = string<br/>    }))<br/>    attached = optional(bool, true)<br/>  }))</pre> | n/a | yes |
| <a name="input_peering_configs"></a> [peering\_configs](#input\_peering\_configs) | A list of maps containing VPC peering configuration details | <pre>list(object({<br/>    vpc_peering_connection_id = string<br/>    destination_cidr_block    = string<br/>    include_intra_routes      = optional(bool, false)<br/>  }))</pre> | `[]` | no |
| <a name="input_provider_credentials"></a> [provider\_credentials](#input\_provider\_credentials) | How to reach the cluster's AWS account. iam\_role\_to\_assume is the full ARN of the role, and iam\_role\_external\_id is the external ID (a UUID) that it requires, both set up with setup-role.sh from https://github.com/GlueOps/aws-customer-access. The external ID is not a secret. name is the provider name registered in AutoGlue. | <pre>object({<br/>    name                 = string<br/>    region               = string<br/>    iam_role_to_assume   = string<br/>    iam_role_external_id = string<br/>  })</pre> | n/a | yes |
| <a name="input_region"></a> [region](#input\_region) | AWS region to deploy resources in | `string` | `"us-west-2"` | no |
| <a name="input_vpc_cidr_block"></a> [vpc\_cidr\_block](#input\_vpc\_cidr\_block) | The CIDR block for the VPC | `string` | n/a | yes |

## Outputs

No outputs.
<!-- END_TF_DOCS -->
