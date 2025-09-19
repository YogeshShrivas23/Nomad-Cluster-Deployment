job "api-service" {
  datacenters = ["prod"]
  type = "service"

  group "api" {
    count = 2

    task "api" {
      driver = "docker"

      config {
        image = "hashicorp/http-echo:latest"
        args = [
          "-text", "Hello from Nomad API Service!",
          "-listen", ":8080"
        ]
        ports = ["http"]
      }

      resources {
        cpu    = 200
        memory = 128
        network {
          mbits = 10
          port "http" {}
        }
      }

      service {
        name = "api-service"
        port = "http"
        tags = ["api", "http-echo"]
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
