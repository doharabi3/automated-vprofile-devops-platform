# Automated Multi-Tier DevOps Platform

An automated, multi-tier application deployment environment built with **Vagrant, VirtualBox, and Shell Provisioning Scripts**. The project demonstrates Infrastructure as Code (IaC), automated service configuration, and centralized infrastructure monitoring using **Zabbix 7.0**.

The platform provisions a distributed VProfile application environment across multiple virtual machines, with each VM responsible for a specific infrastructure component.

## Project Overview

This project automates the deployment and configuration of a multi-tier application infrastructure.

Instead of manually installing and configuring services on every virtual machine, provisioning scripts automate the setup process, making the environment easier to deploy, reproduce, and maintain.

The infrastructure includes:

- Web Tier – Nginx
- Application Tier – Apache Tomcat
- Database Tier – MariaDB
- Messaging Tier – RabbitMQ
- Caching Tier – Memcached
- Monitoring Tier – Zabbix Server and Zabbix Agent 2

## Architecture

| Virtual Machine | IP Address    | Operating System | Role                     |
| --------------- | ------------- | ---------------- | ------------------------ |
| zbx01           | 192.168.56.10 | CentOS Stream 9  | Zabbix Monitoring Server |
| web01           | 192.168.56.11 | Ubuntu 22.04     | Nginx Web Server         |
| app01           | 192.168.56.12 | CentOS Stream 9  | Apache Tomcat            |
| rmq01           | 192.168.56.13 | CentOS Stream 9  | RabbitMQ                 |
| mc01            | 192.168.56.14 | CentOS Stream 9  | Memcached                |
| db01            | 192.168.56.15 | CentOS Stream 9  | MariaDB Database         |

All virtual machines communicate through a private network configured in Vagrant.

## Project Screenshots

### Zabbix Monitoring Dashboard

![Zabbix Dashboard](screenshots/zabbix-dashboard.png)

### Infrastructure Hosts Availability

![Hosts Availability](screenshots/hosts-availability.png)

### Infrastructure Monitoring Metrics

![the platform photo](screenshots/platform.png)

## Technology Stack

| Category               | Technologies                  |
| ---------------------- | ----------------------------- |
| Infrastructure as Code | Vagrant                       |
| Virtualization         | Oracle VirtualBox             |
| Automation             | Bash Shell Scripts            |
| Web Server             | Nginx                         |
| Application Server     | Apache Tomcat                 |
| Database               | MariaDB                       |
| Message Broker         | RabbitMQ                      |
| Caching                | Memcached                     |
| Monitoring             | Zabbix 7.0                    |
| Monitoring Agent       | Zabbix Agent 2                |
| Operating Systems      | Ubuntu 22.04, CentOS Stream 9 |

## Key Features

### 1. Automated Infrastructure Provisioning

- Defined multiple virtual machines using a centralized Vagrantfile.
- Automated VM creation and configuration.
- Assigned static private IP addresses.
- Used dedicated provisioning scripts for each infrastructure service.

### 2. Automated Service Configuration

Each infrastructure component has its own provisioning script:

- `nginx.sh` – Installs and configures Nginx.
- `tomcat.sh` – Installs and configures Apache Tomcat.
- `mariadb.sh` – Installs and configures MariaDB.
- `rabbitmq.sh` – Installs and configures RabbitMQ.
- `memcached.sh` – Installs and configures Memcached.
- `zabbix-server.sh` – Installs and configures the Zabbix monitoring server.
- `zabbix-agent.sh` – Installs and configures Zabbix Agent 2 on monitored hosts.

### 3. Centralized Infrastructure Monitoring

Zabbix 7.0 provides centralized monitoring for the infrastructure.

Monitoring components include:

- Centralized monitoring through Zabbix Server.
- Zabbix Agent 2 installed on infrastructure VMs.
- Passive agent checks.
- Host availability monitoring.
- Infrastructure metrics and monitoring dashboards.

### 4. Reproducible Environment

The infrastructure can be recreated using Vagrant and the provisioning scripts, reducing repetitive manual configuration and improving consistency.

## Project Structure

```text
vprofile-test/
│
├── Vagrantfile
│
├── nginx.sh
├── tomcat.sh
├── mariadb.sh
├── rabbitmq.sh
├── memcached.sh
│
├── zabbix-server.sh
├── zabbix-agent.sh
│
└── README.md
```

_The structure above represents the main infrastructure and provisioning files. Update it if your repository contains additional directories or files._

## Prerequisites

Make sure the following tools are installed on your host machine:

- [Oracle VirtualBox](https://www.virtualbox.org/)
- [Vagrant](https://developer.hashicorp.com/vagrant/install)
- Git
- A system with sufficient RAM and available disk space to run multiple virtual machines.

## Getting Started

### 1. Clone the Repository

```bash
git clone <YOUR_GITHUB_REPOSITORY_URL>
cd vprofile-test
```

### 2. Start the Infrastructure

```bash
vagrant up
```

Vagrant creates the virtual machines and executes their associated provisioning scripts.

### 3. Check VM Status

```bash
vagrant status
```

### 4. Access a Specific VM

```bash
vagrant ssh zbx01
```

You can connect to any VM by replacing `zbx01` with its name.

### 5. Run a Specific Provisioner

To execute a specific provisioning task without rerunning every provisioner:

```bash
vagrant provision mc01 --provision-with zabbix-agent-mc01
```

The same approach can be used with the other named Zabbix agent provisioners.

## Zabbix Monitoring

The Zabbix frontend is accessible at:

```text
http://192.168.56.10/zabbix
```

Default frontend credentials:

```text
Username: Admin
Password: zabbix
```

**Security note:** Change the default password after the first login.

The Zabbix server monitors the infrastructure through Zabbix Agent 2 using passive checks.

| Host  | Agent IP      | Agent Port |
| ----- | ------------- | ---------- |
| zbx01 | 192.168.56.10 | 10050      |
| web01 | 192.168.56.11 | 10050      |
| app01 | 192.168.56.12 | 10050      |
| rmq01 | 192.168.56.13 | 10050      |
| mc01  | 192.168.56.14 | 10050      |
| db01  | 192.168.56.15 | 10050      |

Zabbix Server listens on TCP port `10051`.

## Validation and Testing

The following checks were performed during implementation:

- Verified that the virtual machines were provisioned.
- Checked the status of Zabbix Agent 2 services.
- Verified that remote agents listen on TCP port `10050`.
- Tested passive agent connectivity from the Zabbix server using `zabbix_get`.
- Confirmed successful `agent.ping` responses (`1`) from the five remote infrastructure hosts.
- Accessed the Zabbix frontend and reviewed host availability.

Example connectivity test:

```bash
zabbix_get -s 192.168.56.15 -p 10050 -k agent.ping
```

Expected output:

```text
1
```

## Future Improvements

Potential enhancements for future iterations:

- Introduce Ansible for configuration management.
- Containerize application components using Docker.
- Introduce Kubernetes for container orchestration.
- Improve monitoring with custom dashboards, triggers, and alerting.
- Integrate CI/CD automation.

## Learning Outcomes

This project provided hands-on experience with:

- Infrastructure as Code concepts.
- Automated infrastructure provisioning.
- Linux system administration.
- Bash scripting and service configuration.
- Multi-tier application architecture.
- Network configuration and service connectivity.
- Centralized monitoring using Zabbix.

---

**Project Focus:** Automated Infrastructure Provisioning | Multi-Tier Architecture | Linux Administration | Bash Scripting | Infrastructure Monitoring

**Author:** Duha Hafiz Ibrahim
