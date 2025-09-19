job "hello-world" {
  datacenters = ["prod"]
  type = "service"

  group "web" {
    count = 3

    task "web" {
      driver = "docker"

      config {
        image = "nginx:alpine"
        ports = ["http"]
      }

      resources {
        cpu    = 100
        memory = 64
        network {
          mbits = 10
          port "http" {}
        }
      }

      service {
        name = "hello-world"
        port = "http"
        tags = ["web", "nginx"]
        check {
          type     = "http"
          path     = "/"
          interval = "10s"
          timeout  = "2s"
        }
      }
    }
  }
}
