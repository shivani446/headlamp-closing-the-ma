/*
 * ma-plugin — "Closing the Ma (間)"
 *
 * Three extension points, three gaps closed:
 *   1. registerAppBarAction                  -> "which cluster am I in?"   (env badge: PROD is red)
 *   2. registerResourceTableColumnsProcessor -> "is this in Git?"         (GitOps column on Deployments)
 *   3. registerDetailsViewSection            -> "did Flux reconcile it?"  (owner + Ready + revision)
 */
import {
  ApiProxy,
  registerAppBarAction,
  registerDetailsViewSection,
  registerResourceTableColumnsProcessor,
  Utils,
} from '@kinvolk/headlamp-plugin/lib';
import {
  NameValueTable,
  SectionBox,
  StatusLabel,
} from '@kinvolk/headlamp-plugin/lib/CommonComponents';
import { Chip } from '@mui/material';
import React from 'react';

// ---------- helpers ----------

type FluxOwner = { kind: 'Kustomization' | 'HelmRelease'; name: string; namespace: string };

function getFluxOwner(labels: Record<string, string> = {}): FluxOwner | null {
  if (labels['kustomize.toolkit.fluxcd.io/name']) {
    return {
      kind: 'Kustomization',
      name: labels['kustomize.toolkit.fluxcd.io/name'],
      namespace: labels['kustomize.toolkit.fluxcd.io/namespace'] || 'flux-system',
    };
  }
  if (labels['helm.toolkit.fluxcd.io/name']) {
    return {
      kind: 'HelmRelease',
      name: labels['helm.toolkit.fluxcd.io/name'],
      namespace: labels['helm.toolkit.fluxcd.io/namespace'] || 'flux-system',
    };
  }
  return null;
}

function ownerApiPath(o: FluxOwner) {
  return o.kind === 'Kustomization'
    ? `/apis/kustomize.toolkit.fluxcd.io/v1/namespaces/${o.namespace}/kustomizations/${o.name}`
    : `/apis/helm.toolkit.fluxcd.io/v2/namespaces/${o.namespace}/helmreleases/${o.name}`;
}

// ---------- 1. App bar: environment badge ----------

function EnvBadge() {
  const cluster = Utils.getCluster() || '';
  if (!cluster) return null;
  const isProd = /prod/i.test(cluster);
  const isStaging = /stag/i.test(cluster);
  return (
    <Chip
      size="small"
      label={isProd ? `PROD · ${cluster}` : isStaging ? `STAGING · ${cluster}` : cluster}
      sx={{
        fontWeight: 700,
        mx: 1,
        color: '#fff',
        backgroundColor: isProd ? '#d32f2f' : isStaging ? '#ed6c02' : '#546e7a',
      }}
    />
  );
}
registerAppBarAction(EnvBadge);

// ---------- 2. Table column: "GitOps" on Deployments ----------

registerResourceTableColumnsProcessor(function maGitOpsColumn({ id, columns }) {
  if (id !== 'headlamp-deployments') return columns;
  const withoutOurs = (columns as any[]).filter(c => c?.id !== 'ma-gitops');
  withoutOurs.splice(withoutOurs.length - 1, 0, {
    id: 'ma-gitops',
    label: 'GitOps',
    getValue: (item: any) => {
      const o = getFluxOwner(item?.metadata?.labels);
      return o ? `${o.kind}/${o.name}` : 'Not in Git';
    },
    render: (item: any) => {
      const o = getFluxOwner(item?.metadata?.labels);
      return o ? (
        <StatusLabel status="success">{`${o.kind === 'Kustomization' ? 'ks' : 'hr'}/${o.name}`}</StatusLabel>
      ) : (
        <StatusLabel status="warning">Not in Git</StatusLabel>
      );
    },
  });
  return withoutOurs as typeof columns;
});

// ---------- 3. Details section: Flux owner + reconcile status ----------

function MaGitOpsSection({ resource }: { resource: any }) {
  const owner = getFluxOwner(resource?.metadata?.labels);
  const [flux, setFlux] = React.useState<any>(null);
  const [error, setError] = React.useState<string | null>(null);

  React.useEffect(() => {
    if (!owner) return;
    let cancelled = false;
    ApiProxy.request(ownerApiPath(owner))
      .then((obj: any) => !cancelled && setFlux(obj))
      .catch((e: any) => !cancelled && setError(e?.message || String(e)));
    return () => {
      cancelled = true;
    };
  }, [owner?.kind, owner?.name, owner?.namespace]);

  if (!owner) {
    return (
      <SectionBox title="Ma (間) · GitOps">
        <NameValueTable
          rows={[
            {
              name: 'Managed by',
              value: <StatusLabel status="warning">Nobody — not in Git</StatusLabel>,
            },
            {
              name: 'Why it matters',
              value: 'This runs (and costs money), but no Git repo describes it. It will not come back after a disaster recovery.',
            },
          ]}
        />
      </SectionBox>
    );
  }

  const ready = flux?.status?.conditions?.find((c: any) => c.type === 'Ready');
  const revision =
    flux?.status?.lastAppliedRevision || flux?.status?.lastAttemptedRevision || '—';

  return (
    <SectionBox title="Ma (間) · GitOps">
      <NameValueTable
        rows={[
          { name: 'Managed by', value: `${owner.kind} ${owner.namespace}/${owner.name}` },
          {
            name: 'Reconciled',
            value: error ? (
              <StatusLabel status="error">{`Can't read owner: ${error}`}</StatusLabel>
            ) : !ready ? (
              'Loading…'
            ) : (
              <StatusLabel status={ready.status === 'True' ? 'success' : 'error'}>
                {ready.status === 'True' ? 'Ready' : `Not ready: ${ready.reason}`}
              </StatusLabel>
            ),
          },
          { name: 'Message', value: ready?.message || '—' },
          { name: 'Revision', value: revision },
          { name: 'Suspended', value: flux?.spec?.suspend ? 'Yes' : 'No' },
        ]}
      />
    </SectionBox>
  );
}

registerDetailsViewSection(({ resource }: { resource: any }) => {
  const kind = resource?.kind;
  if (kind !== 'Deployment' && kind !== 'StatefulSet' && kind !== 'DaemonSet') return null;
  return <MaGitOpsSection resource={resource} />;
});
