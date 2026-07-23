# Kubernetes cluster (k3s) + Helm deployment with Terraform

Terraform provisions a single-node Kubernetes cluster (k3s, running on
a plain EC2 instance) and a small network for it to live in. A
separate step (documented in `SETUP.md`, not run by Terraform itself)
uses Helm to deploy a real containerised workload onto that cluster.

## Why this project exists

This is the project that connects two things I've done separately:
using Kubernetes and Helm day-to-day at work (consuming clusters other
people built), and, from project 1, provisioning AWS infrastructure
with Terraform. This one builds the cluster the workloads actually run
on, rather than assuming it already exists.

## Why k3s instead of real EKS

AWS EKS's control plane costs a flat ~$0.10/hour (~$73/month) for as
long as it exists, whether you're using it or not, on top of the
worker node cost -- that's real money for a portfolio project that
mostly sits idle between interviews. k3s is a genuine, CNCF-recognised
Kubernetes distribution (not a toy or a simulation) that runs on a
single ordinary EC2 instance for a few cents an hour, and you tear it
down completely between sessions anyway. Everything you do against
this cluster -- `kubectl`, `helm install`, writing manifests -- is
identical to what you'd do against EKS; the only thing that differs is
who operates the control plane underneath it. That distinction is
worth being able to explain clearly in an interview, and is arguably a
better answer than reciting an EKS setup you can't afford to have kept
running to actually practice on.

## Architecture

```
                        Internet
                           │
                    ┌──────┴──────┐
                    │  Internet   │
                    │  Gateway    │
                    └──────┬──────┘
                           │
      ┌────────────────────┴────────────────────┐
      │            VPC  10.1.0.0/16               │
      │  ┌──────────────────────────────────────┐ │
      │  │      Public subnet  10.1.1.0/24        │ │
      │  │  ┌────────────────────────────────┐   │ │
      │  │  │  EC2 instance (t3.small)         │   │ │
      │  │  │  ┌──────────────────────────┐    │   │ │
      │  │  │  │  k3s (server mode)        │    │   │ │
      │  │  │  │  - control plane          │    │   │ │
      │  │  │  │  - single worker node     │    │   │ │
      │  │  │  │  - Traefik (ingress)      │    │   │ │
      │  │  │  │  - ServiceLB              │    │   │ │
      │  │  │  │    ┌────────────────┐     │    │   │ │
      │  │  │  │    │ podinfo pods    │     │    │   │ │
      │  │  │  │    │ (via Helm)      │     │    │   │ │
      │  │  │  │    └────────────────┘     │    │   │ │
      │  │  │  └──────────────────────────┘    │   │ │
      │  │  │  SG: 22 (you), 6443 (you), 80 (all)│   │ │
      │  │  └────────────────────────────────┘   │ │
      │  └──────────────────────────────────────┘ │
      └─────────────────────────────────────────────┘

Your laptop (kubectl + helm) ──── :6443 ────> control plane
Anyone's browser              ──── :80  ────> podinfo, via ServiceLB
```

## Why these design choices

**Single node, "server" mode.** k3s can run in a proper multi-node
setup (a server plus one or more agents joining it), but for a demo
cluster that adds cost and complexity with nothing to show for it. One
instance running in `server` mode is both the control plane and the
only worker -- exactly enough to prove you can provision a working
cluster and run real workloads on it.

**Terraform provisions the cluster; it does NOT run `helm install`.**
It would be possible to make Terraform SSH into the box and run
`helm install` itself, using a `provisioner "remote-exec"` block. I
deliberately didn't do that -- Terraform provisioners that reach into
a machine and run arbitrary commands are widely considered an
anti-pattern in the Terraform community, because Terraform has no way
to track or manage what they actually did (it just knows "the command
ran," not what state it left behind), so they're brittle and hard to
debug when they fail partway. The cleaner split -- and the one real
teams use -- is: Terraform's job is the infrastructure (the cluster
existing and being reachable); Helm's job is the workload running on
it. Keeping those as two separate, explicit steps is *more* accurate
to how this works in a real job, not less.

**Kubernetes API (6443) restricted to your IP, same as SSH.** Your
kubeconfig is effectively a password for full control of the cluster.
Leaving 6443 open to the world would mean anyone who obtained or
guessed cluster credentials could reach the API from anywhere -- there
should be nothing to reach unless you're already on the allowed IP.

**The TLS `--tls-san` flag in `user_data.sh`.** k3s issues itself a
TLS certificate at install time covering only the addresses it knows
about at that moment (its private IP, `127.0.0.1`, internal DNS
names). Connecting from your own laptop over the internet uses the
instance's *public* IP, which isn't automatically on that list --
without `--tls-san`, `kubectl`/`helm` would fail with a TLS validation
error. `user_data.sh` looks up the instance's own public IP via the
EC2 metadata service and feeds it to the install script so the
certificate is valid for the address you'll actually be connecting to.
This is a real, commonly-hit gotcha with running k3s outside a cloud
provider's own managed Kubernetes offering, and a good one to be able
to explain.

**Exposing podinfo via `type: LoadBalancer`, not `NodePort` or
`Ingress`.** k3s ships with a built-in component called ServiceLB
(formerly "klipper-lb") that makes Kubernetes `Service` objects of
`type: LoadBalancer` actually work on plain infrastructure, by binding
the requested port directly on the node's host network. In a full
cloud environment you'd normally get this via an actual cloud load
balancer (which costs money and takes a minute or two to provision);
ServiceLB gives you the same `kubectl get svc` experience -- an
`EXTERNAL-IP` you can just curl -- for free, on a single node. Worth
knowing this is a k3s-specific convenience and wouldn't be how you'd
expose a service on a bare-upstream Kubernetes cluster.

## Cost note

Unlike project 1, this one is **not** free-tier eligible -- `t3.small`
isn't a free-tier instance size.

| Resource | Approx. cost (eu-west-2) |
|---|---|
| EC2 `t3.small`, on-demand | ~$0.0208/hour (~$0.50/day if left running) |
| 20GB gp3 EBS volume | ~$1.70/month if left running continuously |
| VPC/subnet/IGW/security group | Free |
| S3 + DynamoDB (state) | Effectively $0 |

None of this is expensive for a few hours of active learning, but
unlike project 1 it does add up if left running for days unattended --
see teardown below, and don't skip it.

## Prerequisites

- Everything from project 1 (AWS account, AWS CLI configured,
  Terraform installed).
- An EC2 key pair (can reuse the one from project 1 if it's in the
  same region).
- `kubectl` and `helm` installed locally -- see `SETUP.md` for exact
  install commands.

## How to run it

Full step-by-step, including the Helm deployment and fetching/fixing
the kubeconfig, is in `SETUP.md`. In short:

1. Point `infra/backend.tf` at your existing state bucket/table from
   project 1 (or bootstrap a new one).
2. `terraform init && terraform plan && terraform apply` in `infra/`.
3. Copy the kubeconfig off the instance, edit its server address, and
   confirm `kubectl get nodes` shows it `Ready`.
4. `helm install podinfo` from the public podinfo chart, with
   `service.type=LoadBalancer`.
5. Open `terraform output app_url` in a browser.

## Tearing it down

```bash
cd infra
terraform destroy
```

That's it — the entire cluster (control plane, workloads, everything)
lives on the one EC2 instance, so destroying it removes the whole
stack. There's no separate `helm uninstall` step needed first. Double
check in the AWS console (EC2 → Instances) that the instance is
actually gone afterwards.

## What I'd add next

- **A second node** (`agent` mode, joining the server) to demonstrate
  actual multi-node scheduling rather than a single-node cluster.
- **cert-manager + a real domain** for HTTPS on the demo app -- skipped
  here for the same reason as project 1 (needs a domain to issue a
  certificate against).
- **A GitOps deployment path** (Flux or Argo CD watching a Git repo and
  applying changes automatically) instead of running `helm install` by
  hand -- the natural next step once you're comfortable with Helm
  itself, and ties neatly into project 3's CI/CD theme.

## This project on my CV

> Provisioned a Kubernetes cluster with Terraform and deployed
> containerised workloads via Helm.

The cluster is real, self-managed Kubernetes (not a hosted control
plane abstracting the hard parts away), and the Helm deployment is a
genuinely separate step against it -- both halves of that sentence are
backed by something I can walk through and explain, not just a command
I ran once.
