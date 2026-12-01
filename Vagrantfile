
Vagrant.configure("2") do |config|
  config.hostmanager.enabled = true
  config.hostmanager.manage_host = true

  # Zabbix Server VM
  config.vm.define "zbx01" do |zbx01|
    zbx01.vm.box = "eurolinux-vagrant/centos-stream-9"
    zbx01.vm.hostname = "zbx01"
    zbx01.vm.network "private_network", ip: "192.168.56.10"

    zbx01.vm.provider "virtualbox" do |vb|
      vb.memory = "2048"
      vb.cpus = 2
    end

    zbx01.vm.provision "shell",
      path: "zabbix-server.sh",
      privileged: true
  end

  # DB VM
  config.vm.define "db01" do |db01|
    db01.vm.box = "eurolinux-vagrant/centos-stream-9"
    db01.vm.hostname = "db01"
    db01.vm.network "private_network", ip: "192.168.56.15"

    db01.vm.provider "virtualbox" do |vb|
      vb.memory = "2048"
    end

    db01.vm.provision "shell",
      path: "mariadb.sh",
      privileged: true

    db01.vm.provision "shell",
      name: "zabbix-agent-db01",
      path: "zabbix-agent.sh",
      privileged: true,
      args: ["db01"]
  end

  # Memcache VM
  config.vm.define "mc01" do |mc01|
    mc01.vm.box = "eurolinux-vagrant/centos-stream-9"
    mc01.vm.hostname = "mc01"
    mc01.vm.network "private_network", ip: "192.168.56.14"

    mc01.vm.provider "virtualbox" do |vb|
      vb.memory = "900"
    end

    mc01.vm.provision "shell",
      path: "memcached.sh",
      privileged: true

    mc01.vm.provision "shell",
      name: "zabbix-agent-mc01",
      path: "zabbix-agent.sh",
      privileged: true,
      args: ["mc01"]
  end

  # RabbitMQ VM
  config.vm.define "rmq01" do |rmq01|
    rmq01.vm.box = "eurolinux-vagrant/centos-stream-9"
    rmq01.vm.hostname = "rmq01"
    rmq01.vm.network "private_network", ip: "192.168.56.13"

    rmq01.vm.provider "virtualbox" do |vb|
      vb.memory = "600"
    end

    rmq01.vm.provision "shell",
      path: "rabbitmq.sh",
      privileged: true

    rmq01.vm.provision "shell",
      name: "zabbix-agent-rmq01",
      path: "zabbix-agent.sh",
      privileged: true,
      args: ["rmq01"]
  end

  # Tomcat VM
  config.vm.define "app01" do |app01|
    app01.vm.box = "eurolinux-vagrant/centos-stream-9"
    app01.vm.hostname = "app01"
    app01.vm.network "private_network", ip: "192.168.56.12"

    app01.vm.provider "virtualbox" do |vb|
      vb.memory = "4200"
    end

    app01.vm.provision "shell",
      path: "tomcat.sh",
      privileged: true

    app01.vm.provision "shell",
      name: "zabbix-agent-app01",
      path: "zabbix-agent.sh",
      privileged: true,
      args: ["app01"]
  end

  # Nginx VM
  config.vm.define "web01" do |web01|
    web01.vm.box = "ubuntu/jammy64"
    web01.vm.hostname = "web01"
    web01.vm.network "private_network", ip: "192.168.56.11"

    web01.vm.provider "virtualbox" do |vb|
      vb.gui = false
      vb.memory = "800"
    end

    web01.vm.provision "shell",
      path: "nginx.sh",
      privileged: true

    web01.vm.provision "shell",
      name: "zabbix-agent-web01",
      path: "zabbix-agent.sh",
      privileged: true,
      args: ["web01"]
  end

end
