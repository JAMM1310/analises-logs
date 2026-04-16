module LogCatalog
  DEFAULT_TYPE = "apache".freeze

  OPTIONS = [
    [ "Apache HTTP Server", "apache" ],
    [ "Nginx", "nginx" ],
    [ "OpenSSH", "openssh" ],
    [ "Microsoft IIS", "iis" ],
    [ "Apache Tomcat", "tomcat" ],
    [ "Gunicorn", "gunicorn" ],
    [ "HAProxy", "haproxy" ],
    [ "Traefik", "traefik" ],
    [ "Caddy", "caddy" ],
    [ "Envoy Proxy", "envoy" ],
    [ "Syslog / rsyslog", "syslog" ],
    [ "systemd Journal", "systemd_journal" ],
    [ "PostgreSQL", "postgresql" ],
    [ "MySQL", "mysql" ],
    [ "MongoDB", "mongodb" ],
    [ "Redis", "redis" ],
    [ "Elasticsearch", "elasticsearch" ],
    [ "RabbitMQ", "rabbitmq" ],
    [ "Docker", "docker" ],
    [ "Kubernetes", "kubernetes" ],
    [ "Fail2ban", "fail2ban" ],
    [ "Postfix", "postfix" ],
    [ "Dovecot", "dovecot" ],
    [ "vsftpd", "vsftpd" ],
    [ "Samba", "samba" ]
  ].freeze

  TYPES = OPTIONS.map(&:last).freeze

  def self.valid_type?(log_type)
    TYPES.include?(log_type.to_s)
  end
end
