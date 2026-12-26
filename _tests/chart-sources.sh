#!/usr/bin/env bash
# Chart publication and consumption must stay inside the drycc Harbor project.
#
# Runs with host bash only: no cluster, no network, no registry login. The
# assertions read the tracked Chart.yaml, the installer, and the Woodpecker
# chart pipeline and fail when a chart URL points at the ownerless legacy
# `charts`/`charts-testing` project or when the pipeline substitutes a
# different repository for the one the installer consumes.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHART="$ROOT/charts/resources/Chart.yaml"
PIPELINE="$ROOT/.woodpecker/chart.yaml"
INSTALLER="$ROOT/install.sh"

PUBLISH_REPO='oci://$DRYCC_REGISTRY/$CI_REPO_OWNER/$([ -z $CI_COMMIT_TAG ] && echo charts-testing || echo charts)'
DEPENDENCY_REPO='oci://$DEV_REGISTRY/drycc/$([ -z $CI_COMMIT_TAG ] && echo charts-testing || echo charts)'

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

# Service Catalog is published by drycc-addons/service-catalog into the same
# owner-scoped project the installer consumes, so its install step must stay.
grep -q 'helm_upgrade catalog $CHARTS_URL/catalog' "$INSTALLER" \
  || fail "install_catalog must resolve the catalog chart from CHARTS_URL"

# The installer consumes component charts from the drycc-addons Harbor project:
# resources, helmbroker, and service-catalog all publish through their own
# pipeline's $CI_REPO_OWNER, which is drycc-addons for each of them.
grep -qF 'CHARTS_URL=oci://registry.mxcdp.com/drycc-addons/$' "$INSTALLER" \
  || fail "install.sh does not use the drycc-addons Harbor project on registry.mxcdp.com"
! grep -qF 'CHARTS_URL=oci://registry.drycc.dev/drycc-addons/$' "$INSTALLER" \
  || fail "install.sh still points at registry.drycc.dev for drycc-addons charts"

# The chart never hardcodes a component repository: the pipeline substitutes
# the channel-specific project so tag and non-tag builds resolve alike.
grep -q 'repository: {{repository}}' "$CHART" \
  || fail "Chart.yaml must keep the {{repository}} placeholder for components"
! grep -q 'registry.drycc.dev/charts' "$CHART" \
  || fail "Chart.yaml still references the ownerless legacy project"

# Publication uses this repository's owner (drycc-addons), while valkey and
# database dependencies resolve from their publisher's drycc project.
grep -qF "helm push \$\${CI_REPO_NAME}-\$CHART_VERSION.tgz ${PUBLISH_REPO}" "$PIPELINE" \
  || fail "chart publication is not scoped to the repository owner"
grep -qF "sed -i s#{{repository}}#${DEPENDENCY_REPO}#g" "$PIPELINE" \
  || fail "the pipeline does not resolve dependencies from the drycc project"
grep -q 'helm package -u' "$PIPELINE" \
  || fail "the pipeline must resolve dependencies before packaging"

printf 'chart source assertions passed\n'
