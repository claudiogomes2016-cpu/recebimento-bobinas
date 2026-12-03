-- =====================================================================
-- ATIVA o KPI de CONTROLE DE ESPESSURA (leitura da etiqueta da bobina)
-- Como usar: Supabase → SQL Editor → New query → cole TUDO → Run. (Pode rodar mais de uma vez.)
-- NÃO altera nada do que já existe: só cria uma tabela NOVA, ligada aos recebimentos.
-- Data, nota fiscal e fornecedor vêm do próprio recebimento (não são copiados).
-- =====================================================================
create table if not exists public.espessura_bobinas (
  id              uuid primary key default gen_random_uuid(),
  recebimento_id  uuid not null references public.recebimentos_bobinas(id) on delete cascade,
  bobina          smallint not null check (bobina in (1,2)),
  classe          text check (classe is null or classe in ('L','M','H')),
  espessura_mm    numeric(7,4) check (espessura_mm is null or (espessura_mm > 0 and espessura_mm < 50)),
  lote            text,                       -- Coil No. (Nanshan) / Lot No. (Xiamen)
  origem          text not null default 'ocr' check (origem in ('ocr','manual')),
  confianca       numeric(5,1),               -- confiança da leitura automática (0-100)
  texto_ocr       text,                       -- texto lido da etiqueta (auditoria)
  evidencia_tipo  text,                       -- qual foto foi lida (etiqueta-1, etiqueta-2...)
  atualizado_por  text,
  criado_em       timestamptz not null default now(),
  atualizado_em   timestamptz not null default now(),
  unique (recebimento_id, bobina)
);
-- campos da v2 (espessura real medida, tolerância e de onde veio a classe). Se já rodou a versão anterior, rodar de novo só acrescenta:
alter table public.espessura_bobinas add column if not exists espessura_real_mm numeric(7,4);
alter table public.espessura_bobinas add column if not exists tolerancia_mm numeric(6,4);
alter table public.espessura_bobinas add column if not exists classe_fonte text;
alter table public.espessura_bobinas drop constraint if exists esp_classe_fonte;
alter table public.espessura_bobinas add constraint esp_classe_fonte check (classe_fonte is null or classe_fonte in ('etiqueta','calculada','manual'));
alter table public.espessura_bobinas alter column espessura_mm type numeric(7,4);

create index if not exists idx_esp_rec on public.espessura_bobinas (recebimento_id);
create index if not exists idx_esp_classe on public.espessura_bobinas (classe);

alter table public.espessura_bobinas enable row level security;
drop policy if exists esp_select on public.espessura_bobinas;
drop policy if exists esp_insert on public.espessura_bobinas;
drop policy if exists esp_update on public.espessura_bobinas;
drop policy if exists esp_delete on public.espessura_bobinas;
create policy esp_select on public.espessura_bobinas for select to authenticated using (true);
create policy esp_insert on public.espessura_bobinas for insert to authenticated with check (true);
create policy esp_update on public.espessura_bobinas for update to authenticated using (true) with check (true);
create policy esp_delete on public.espessura_bobinas for delete to authenticated using (true);
grant select, insert, update, delete on public.espessura_bobinas to authenticated;

-- avisa a API do Supabase que existe uma tabela nova (o app enxerga na hora)
notify pgrst, 'reload schema';

-- conferência
select count(*) as leituras_de_espessura from public.espessura_bobinas;
