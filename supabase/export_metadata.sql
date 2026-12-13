-- Consulta de leitura. Executar no SQL Editor e exportar o resultado como CSV.
SELECT 'columns' AS section, to_jsonb(c) AS definition
FROM information_schema.columns c WHERE table_schema = 'public'
UNION ALL
SELECT 'constraints', jsonb_build_object('table', t.relname, 'name', c.conname, 'definition', pg_get_constraintdef(c.oid))
FROM pg_catalog.pg_constraint c JOIN pg_catalog.pg_class t ON t.oid = c.conrelid
JOIN pg_catalog.pg_namespace n ON n.oid = t.relnamespace WHERE n.nspname = 'public'
UNION ALL
SELECT 'indexes', to_jsonb(i) FROM pg_catalog.pg_indexes i WHERE schemaname = 'public'
UNION ALL
SELECT 'triggers', jsonb_build_object('schema', n.nspname, 'table', t.relname, 'definition', pg_get_triggerdef(tr.oid), 'enabled', tr.tgenabled)
FROM pg_catalog.pg_trigger tr JOIN pg_catalog.pg_class t ON t.oid = tr.tgrelid
JOIN pg_catalog.pg_namespace n ON n.oid = t.relnamespace
JOIN pg_catalog.pg_proc p ON p.oid = tr.tgfoid
JOIN pg_catalog.pg_namespace pn ON pn.oid = p.pronamespace
WHERE NOT tr.tgisinternal AND (n.nspname = 'public' OR (n.nspname = 'auth' AND t.relname = 'users' AND pn.nspname = 'public'))
UNION ALL
SELECT 'rls_and_relation_acl', jsonb_build_object('name', c.relname, 'kind', c.relkind, 'rls', c.relrowsecurity, 'force_rls', c.relforcerowsecurity, 'acl', coalesce(c.relacl, acldefault(CASE WHEN c.relkind = 'S' THEN 's'::"char" ELSE 'r'::"char" END, c.relowner)))
FROM pg_catalog.pg_class c JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname = 'public' AND c.relkind IN ('r','S')
UNION ALL
SELECT 'function_acl', jsonb_build_object('name', p.proname, 'arguments', pg_get_function_identity_arguments(p.oid), 'acl', coalesce(p.proacl, acldefault('f', p.proowner)), 'config', p.proconfig)
FROM pg_catalog.pg_proc p JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'public' AND p.prokind = 'f'
UNION ALL
SELECT 'policies', to_jsonb(p) FROM pg_catalog.pg_policies p WHERE schemaname = 'public'
UNION ALL
SELECT 'realtime', to_jsonb(p) FROM pg_catalog.pg_publication_tables p WHERE schemaname = 'public'
UNION ALL
SELECT 'seed_nights', to_jsonb(n) FROM public.nights n
UNION ALL
SELECT 'seed_balance', to_jsonb(b) FROM public.game_balance_settings b
ORDER BY 1;
