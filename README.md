# 🛡️ Project: Automated Cloud Incident Response Sandbox

[![Terraform](https://img.shields.io/badge/Infrastructure_as_Code-Terraform-7B42BC?logo=terraform)](https://www.terraform.io/)
[![Python](https://img.shields.io/badge/Language-Python_3.11-3776AB?logo=python&logoColor=white)](https://www.python.org/)
[![AWS](https://img.shields.io/badge/Cloud-AWS-FF9900?logo=amazon-aws&logoColor=white)](https://aws.amazon.com/)

An automated incident response pipeline engineered to intercept, analyze, and instantly neutralize brute-force network threats. This architecture acts as a functional cloud security sandbox, combining wide-open infrastructure bait with a serverless containment script that snaps shut in milliseconds. Very safe. Very secure. **Very Nice, Very Evil.**

<p align="center">
  <img src="https://tenor.com/view/danhausen-aew-all-elite-wrestling-gif-26256125.gif" alt="Danhausen Very Nice Very Evil" width="300"/>
</p>

---

## 📐 The Architecture Blueprint

This sandbox establishes an isolated network environment designed to simulate a real-world Security Operations Center (SOC) triage workflow.

1. **The Perimeter:** A dedicated, isolated **Virtual Private Cloud (VPC)** and **Public Subnet** segmented entirely away from production assets.
2. **The Bait:** An **EC2 Virtual Server (t3.micro)** deployed with an intentionally loose, global Inbound Security Group rule on **Port 22 (SSH)**.
3. **The Sensor:** **AWS GuardDuty** analyzing network metadata streams to flag incoming automated brute-force scripts (`UnauthorizedAccess:EC2/SSHBruteForce`).
4. **The Central Nervous System:** An **Amazon EventBridge** rule filtering for specific threat signatures and routing the payload instantly.
5. **The Bouncer (Containment):** A serverless **AWS Lambda** function executing a custom **Python script (`boto3`)** that programmatically revokes the wide-open firewall rule, containing the threat under 5 seconds.

---

## 🛠️ Codebase Anatomy

The blueprint is strictly modularized for clean deployments:

- 📄 `providers.tf` — Pinpoints cloud vendor endpoints and locks provider versions.
- 📄 `main.tf` — Provisions core network borders, firewalls, and compute bait.
- 📄 `automation.tf` — Packages code, establishes IAM execution policies, and links event routers.
- 📄 `lambda_function.py` — The event-driven Python script interacting with the AWS EC2 API.

---

## 🚀 Deployment & Operational Lifecycle

### 1. Initialization

Prepare the workspace and fetch the latest Cloud vendor plugins:

```bash
terraform init
```

```bash
terraform plan
```

```bash
terraform apply
```

```bash
terraform destroy
```

## 🧠 Defensive Security & SecOps Lessons Learned

The blueprint is strictly modularized for clean deployments:

- Event-Driven Remediation: Transitioned from manual alert review to designing automated containment workflows, lowering the Mean Time to Containment (MTTC).
- Identity Governance & Least Privilege: Configured granular execution roles within the AWS Identity and Access Management (IAM) policy engine, restricting the serverless script only to necessary security group modifications.
- Logging & Continuous Auditing: Monitored syntax error handling and manual test invocations through AWS CloudWatch Log Streams.
- Agile Deployment Strategy: Adapted the architecture mid-flight to account-level API constraints by managing resource lifecycles modularly.

---
