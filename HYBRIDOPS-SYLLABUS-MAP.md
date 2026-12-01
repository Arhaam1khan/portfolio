# HYBRIDOPS portfolio CI bootstrap — INT378 mapping

This kit implements the first CI/CD and DevSecOps slice of the HYBRIDOPS project.

## Syllabus coverage in this kit

- Unit III — Agile and CI/CD: Jenkins pipeline, GitHub checkout, locked dependency installation, lint and static build.
- Unit V — DevSecOps and Cloud Security: Gitleaks secret detection, Trivy filesystem and image scans, npm audit, non-root container runtime, and scan report archiving.
- Unit I — Advanced Cloud Infrastructure: Docker image packaging and container lifecycle foundation.
- Practical 4 — Docker image build and container packaging foundation. Running/publishing/pulling the image is intentionally deferred until the host Docker firewall is integrated and the registry credentials are configured.
- Practical 6 — Jenkins/GitHub integration and automated build stages. A secure webhook path is a later step because Jenkins is private-only behind an SSH tunnel.
- Practical 7 — Source, image and secret scanning with archived reports.

## Explicitly not implemented by this kit

- No public Jenkins listener or inbound webhook endpoint.
- No arbitrary-repository execution. The Jenkinsfile allowlists the portfolio repository.
- No Docker Hub push, cloud deployment, or local container deployment. The image is built and scanned locally on the trusted agent; publication/deployment is a later gated stage.
- No S3 storage overflow.

## Build artifact

The portfolio uses Next.js static export (`output: "export"`), so the expected output is `out/index.html`. The Dockerfile packages this static output with an unprivileged Nginx runtime listening on port 8080 inside the container.
