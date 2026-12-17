# Drycc Resources — Agent Instructions

> Component of the Drycc Workflow platform. `../workflow/AGENTS.md` defines
> the platform-wide rules — Language, commit format, design and test
> discipline, the Controller API contract, and CI-injected build variables
> (DEV_REGISTRY/CODENAME) — and they apply in full here. This file adds
> only the rules specific to this repository; update it in the same commit
> that changes them.

## Project

Drycc Resources is a standalone service extracted from the Drycc
Controller. It manages Kubernetes Service Catalog (svcat) resources —
provisioning, binding, and lifecycle management of external services for
applications.

## Testing

To run tests, set the build variables to the values of your environment
(never hardcode a registry host or a base-image codename — see
CI-Injected Build Variables in `../workflow/AGENTS.md`):

```bash
export DEV_REGISTRY=<your build registry>
export CODENAME=<your base-image codename>
make test
```

This will run:
- `test-style` — flake8 linting
- `test-unit` — Django unit tests with coverage
