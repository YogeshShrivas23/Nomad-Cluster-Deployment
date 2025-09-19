job "batch-processor" {
  datacenters = ["prod"]
  type = "batch"

  group "batch" {
    count = 1

    task "processor" {
      driver = "docker"

      config {
        image = "alpine:latest"
        command = "sh"
        args = [
          "-c",
          "echo 'Processing batch job...' && sleep 30 && echo 'Batch job completed successfully!'"
        ]
      }

      resources {
        cpu    = 100
        memory = 64
      }

      restart {
        attempts = 2
        interval = "30m"
        delay    = "15s"
        mode     = "fail"
      }
    }
  }
}
