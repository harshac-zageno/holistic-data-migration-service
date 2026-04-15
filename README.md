# Add a new service

Purpose of this document is to outline the steps to add a new service to the new k8s environment

## Prerequisites

- Helm3:  

- Gcloud:  

- Lens (Optional)

## Assumption

For the purpose of this guide we are assuming that we are adding a service to the development cluster in europe-west3 region.

**In order to deploy service in multiple environments and regions repeat the steps with :star2:.**

Multiple, region specific values files are located under ```gitops``` folder

Note - Dev env has only europe-west3 (DE) Cluster. Staging and Production envs have 3 clusters (DE/US/UK). Be mindful of the region in which the service has to be deployed on these envs.

Currently the microservices do not have feature/QA env. 

## Steps

### Github-Actions permissions

To allow github-actions to run in your repo add your new service repo name here: https://github.com/ZAGENO/gcp-bootstrap/blob/bb56bab20bcb456bc814bbecdc2739d270083865/modules/bootstrap/github_actions.tf#L67

### Create artifact-registry repository

1. Navigate to https://console.cloud.google.com/artifacts/browse/prj-dev-pygeno-ca7b?project=prj-dev-pygeno-ca7b

2. Create repository

3. Add your service name

4. Select europe-west3 region

### Github-action workflows

1. Navigate to your service repo

2. Create a branch named development

3. Switch to developmentbranch

4. Copy ```.github/workflowsfolder```
From above
To your service-repo

5. Update the value of the below variable to your service name in the build-and-push-image.yaml file

```
env:
  image_name: <service-name>
```

### Run build-and-push-image workflow

1. Run the build-and-push-image workflow by introducing a change and merging the change to the development branch.

2. Navigate to artifact-registry and save the latest image-tag!

### Service-account

1. Add below terraform code to name the service-account
Path: https://github.com/ZAGENO/gcp-pygeno/blob/development/environments/global.hcl 

```
<service-name>_identity_namespace = "<service-name>"
<service-name>_service_account_name = "<service-name>"
```

2. Add the below terraform code to create google workload-identity
Path: https://github.com/ZAGENO/gcp-pygeno/blob/fd08f8544ae2af1253fc4c8b56fddeeaa3a6c884/modules/iam/variables.tf#L100

```
variable "<service-name>_service_account_name" {
  type = string
}

variable "<service-name>_roles" {
  type        = list(string)
  default = []
}

variable "<service-name>_identity_namespace" {
  type = string
}
```

AND

Path: https://github.com/ZAGENO/gcp-pygeno/blob/fd08f8544ae2af1253fc4c8b56fddeeaa3a6c884/modules/iam/main.tf#L82

```
module "<service-name>_workload_identity" {
  source              = "terraform-google-modules/kubernetes-engine/google//modules/workload-identity"
  project_id          = local.project_id
  name                = var.<service-name>_service_account_name
  namespace           = var.<service-name>_identity_namespace
  roles               = var.<service-name>_roles
  use_existing_gcp_sa = false
  use_existing_k8s_sa = true
  annotate_k8s_sa     = false
}
```

### Helm-chart

1. Navigate to your new service repo.

2. Copy chartsfolderFrom  To your service-repo

3. Find and replace ```<service-name>`` with the name of your service

4. :star2: Update the environment variables env as per your service needs
Path: https://github.com/ZAGENO/microservice-template/blob/6ff951402dadf0cb696996c244a7e1b38c9b2280/charts/<service-name>/values-development-europe-west3.yaml#L14

5. :star2: Within your helm-charts add a values file with following name

```
values-<cluster_environment>-<cluster_region>.yaml
```

6. :star2: Add the following values in the above file

```
ingress:
  hosts:
    - host: development-<service-name>.zageno.com
      paths:
        - path: /
          pathType: ImplementationSpecific
  tls:
   - secretName: <service-name>-tls
     hosts:
       - development-<service-name>.zageno.com

site_country: us
```

7. Test the helm-chart by running the following command in dry-run phase

```
helm install <service-name> -n <service-name> ./charts/<service-name> -f ./charts/<service-name>/values.yaml -f ./charts/<service-name>/values-development-eurome-west3.yaml --dry-run
```

### Flux

#### Base Helm-release

1. Copy ```base/<service-name>``` folder
From above
To your service-repo

2. Find and replace ```<service-name>``` with the name of your service

#### Environment Helm-release

1. :star2: Copy ```development/europe-west3/<service-name>``` folder
From above
To your service-repo

2. :star2: Find and replace ```<service-name>``` with the name of your service

3. :star2: Replace <image-tag> with the output of Step 2 from Run build-and-push-image workflow section

4. :star2: Add your service-name in the environment kustomization.yaml
Path: https://github.com/ZAGENO/gcp-flux/blob/development/apps/development/europe-west3/kustomization.yaml 

### Cloudflare

Note: If your service does not need to be exposed to internet, you can skip this step

1. Add the below terraform code to create cloudflare records
Path: https://github.com/ZAGENO/gcp-pygeno/blob/fd08f8544ae2af1253fc4c8b56fddeeaa3a6c884/environments/development/us-west1/cloudflare/module.hcl#L19

```
<service-name>_record_name = "development-<service-name>.zageno.com"
```

Path: https://github.com/ZAGENO/gcp-pygeno/blob/fd08f8544ae2af1253fc4c8b56fddeeaa3a6c884/modules/cloudflare/variables.tf#L102

```
variable "<service-name>_record_name" {
  type = string
  validation {
    condition     = length(var.<service-name>_record_name) > 0
    error_message = "Must be a non-empty string."
  }
}

variable "<service-name>_record_value" {
  default = ""
}

variable "<service-name>_record_type" {
  default = "A"
}
variable "<service-name>_record_ttl" {
  default = "300"
}
```

Path: https://github.com/ZAGENO/gcp-pygeno/blob/fd08f8544ae2af1253fc4c8b56fddeeaa3a6c884/modules/cloudflare/records.tf#L10

```
<service-name>_record_value = var.<service-name>_record_value == "" ? var.ingress_ip : var.<service-name>_record_value
```

Path: https://github.com/ZAGENO/gcp-pygeno/blob/fd08f8544ae2af1253fc4c8b56fddeeaa3a6c884/modules/cloudflare/records.tf#L52

```
resource "cloudflare_record" "<service-name>" {
  zone_id = var.cloudflare_zone_id
  name    = var.<service-name>_record_name
  value   = local.<service-name>_record_value
  type    = var.<service-name>_record_type
  ttl     = var.<service-name>_record_ttl
  proxied = false
}
```
