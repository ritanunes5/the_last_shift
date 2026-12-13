-- The Last Shift: funcoes exportadas do Supabase
SET check_function_bodies = false;

CREATE OR REPLACE FUNCTION public.admin_delete_score(p_score_id bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
    if not coalesce(public.is_admin(), false) then
        raise exception 'Acesso negado';
    end if;

    delete from public.scores
    where id = p_score_id;

    if not found then
        raise exception 'Pontuacao inexistente';
    end if;
end;
$function$;

CREATE OR REPLACE FUNCTION public.admin_list_scores(p_offset integer DEFAULT 0, p_limit integer DEFAULT 100)
 RETURNS TABLE(id bigint, username text, night_number integer, score integer, tasks_completed integer, survived boolean, created_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
    if not coalesce(public.is_admin(), false) then
        raise exception 'Acesso negado';
    end if;

    return query
    select
        s.id,
        p.username,
        n.number,
        s.score,
        s.tasks_completed,
        s.survived,
        s.created_at
    from public.scores s
    join public.profiles p
        on p.id = s.player_id
    join public.nights n
        on n.id = s.night_id
    order by s.score desc, s.id desc
    limit least(greatest(coalesce(p_limit, 100), 1), 200)
    offset greatest(coalesce(p_offset, 0), 0);
end;
$function$;

CREATE OR REPLACE FUNCTION public.admin_send_game_notification(p_title text, p_message text)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
    v_count integer;
begin
    if not coalesce(public.is_admin(), false) then
        raise exception 'Acesso negado';
    end if;

    if p_title is null
       or char_length(trim(p_title)) not between 1 and 100
       or p_message is null
       or char_length(trim(p_message)) not between 1 and 500
    then
        raise exception 'Mensagem invalida';
    end if;

    insert into public.game_notifications (
        player_id,
        title,
        message,
        type,
        target_route
    )
    select
        p.id,
        trim(p_title),
        trim(p_message),
        'announcement',
        '/menu'
    from public.profiles p
    where p.role = 'player'
      and p.is_blocked = false;

    get diagnostics v_count = row_count;

    return v_count;
end;
$function$;

CREATE OR REPLACE FUNCTION public.admin_set_player_blocked(p_player_id uuid, p_blocked boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN

    IF NOT public.is_admin() THEN
        RAISE EXCEPTION 'Sem permissões de administrador';
    END IF;

    IF p_player_id IS NULL OR p_blocked IS NULL THEN
        RAISE EXCEPTION 'Parâmetros inválidos';
    END IF;

    IF p_player_id = auth.uid() AND p_blocked THEN
        RAISE EXCEPTION 'Não podes bloquear a tua própria conta';
    END IF;

    UPDATE public.profiles
    SET is_blocked = p_blocked
    WHERE id = p_player_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Utilizador não encontrado';
    END IF;

END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_set_player_role(p_player_id uuid, p_role text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    active_admins integer;
BEGIN
    -- Confirmar que quem executa é administrador
    IF NOT (SELECT public.is_admin()) THEN
        RAISE EXCEPTION 'Sem permissões de administrador';
    END IF;

    -- Validar o cargo pretendido
    IF p_role NOT IN ('admin', 'player') THEN
        RAISE EXCEPTION 'Cargo inválido';
    END IF;

    -- Impedir alterações ao próprio cargo
    IF p_player_id = (SELECT auth.uid()) THEN
        RAISE EXCEPTION 'Não podes alterar o teu próprio cargo';
    END IF;

    -- Verificar se o utilizador existe
    IF NOT EXISTS (
        SELECT 1
        FROM public.profiles
        WHERE id = p_player_id
    ) THEN
        RAISE EXCEPTION 'Utilizador não encontrado';
    END IF;

    -- Impedir a remoção do último administrador ativo
    IF p_role = 'player' AND EXISTS (
        SELECT 1
        FROM public.profiles
        WHERE id = p_player_id
          AND role = 'admin'
          AND is_blocked = false
    ) THEN
        SELECT COUNT(*)
        INTO active_admins
        FROM public.profiles
        WHERE role = 'admin'
          AND is_blocked = false;

        IF active_admins <= 1 THEN
            RAISE EXCEPTION 'Não podes remover o último administrador ativo';
        END IF;
    END IF;

    -- Atualizar o cargo
    UPDATE public.profiles
    SET role = p_role
    WHERE id = p_player_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_update_game_balance(p_speed_multiplier double precision, p_energy_multiplier double precision)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
    if not coalesce(public.is_admin(), false) then
        raise exception 'Acesso negado';
    end if;

    if p_speed_multiplier is null
       or p_speed_multiplier not between 0.5 and 2.0
       or p_energy_multiplier is null
       or p_energy_multiplier not between 0.5 and 2.0
    then
        raise exception 'Parametros invalidos';
    end if;

    update public.game_balance_settings
    set
        speed_multiplier = p_speed_multiplier,
        energy_multiplier = p_energy_multiplier,
        updated_at = now()
    where id = 1;

    if not found then
        raise exception 'Configuracao inexistente';
    end if;
end;
$function$;

CREATE OR REPLACE FUNCTION public.get_admin_stats()
 RETURNS TABLE(total_players bigint, new_last_7_days bigint, nights_completed bigint, total_scores bigint)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.is_admin() then
    raise exception 'Sem permissão';
  end if;
  return query
  select
    (select count(*) from public.profiles),
    (select count(*) from public.profiles where created_at > now() - interval '7 days'),
    (select count(*) from public.scores where survived),
    (select count(*) from public.scores);
end;
$function$;

CREATE OR REPLACE FUNCTION public.get_game_balance_settings()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
    v_settings jsonb;
begin
    if auth.uid() is null or not exists (
        select 1
        from public.profiles
        where id = auth.uid()
          and is_blocked = false
    ) then
        raise exception 'Acesso negado';
    end if;

    select jsonb_build_object(
        'speed_multiplier', s.speed_multiplier,
        'energy_multiplier', s.energy_multiplier,
        'updated_at', s.updated_at
    )
    into v_settings
    from public.game_balance_settings s
    where s.id = 1;

    return v_settings;
end;
$function$;

CREATE OR REPLACE FUNCTION public.get_leaderboard()
 RETURNS TABLE(rank bigint, player_id uuid, username text, best_score integer)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$

    WITH best AS (
        SELECT
            s.player_id,
            MAX(s.score) AS best_score
        FROM public.scores s
        GROUP BY s.player_id
    ),
    ranked AS (
        SELECT
            RANK() OVER (
                ORDER BY b.best_score DESC
            ) AS rank,

            ROW_NUMBER() OVER (
                ORDER BY b.best_score DESC, b.player_id ASC
            ) AS position,

            b.player_id,
            p.username,
            b.best_score

        FROM best b
        JOIN public.profiles p
            ON p.id = b.player_id

        WHERE NOT p.is_blocked
    )

    SELECT
        r.rank,
        r.player_id,
        r.username,
        r.best_score

    FROM ranked r

    WHERE r.position <= 10
        OR r.player_id = auth.uid()

    ORDER BY r.position;

$function$;

CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  insert into public.profiles (id, username)
  values (new.id, coalesce(new.raw_user_meta_data->>'username', split_part(new.email, '@', 1)));
  insert into public.player_progress (player_id) values (new.id);
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.is_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
    SELECT EXISTS (
        SELECT 1
        FROM public.profiles
        WHERE id = (SELECT auth.uid())
          AND role = 'admin'
          AND is_blocked = false
    );
$function$;

CREATE OR REPLACE FUNCTION public.mark_game_notification_read(p_notification_id bigint)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
    update public.game_notifications
    set is_read = true
    where id = p_notification_id
      and player_id = auth.uid();
end;
$function$;

CREATE OR REPLACE FUNCTION public.notify_night_unlocked()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
    v_previous_night integer;
begin
    if tg_op = 'INSERT' then
        v_previous_night := 1;
    else
        v_previous_night := old.highest_unlocked_night;
    end if;

    if new.highest_unlocked_night > v_previous_night then
        insert into public.game_notifications (
            player_id,
            title,
            message,
            type,
            target_route
        )
        values (
            new.player_id,
            'Nova noite desbloqueada!',
            'Parabéns! Desbloqueaste a Noite '
                || new.highest_unlocked_night || '.',
            'night_unlocked',
            '/select-night'
        );
    end if;

    return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.protect_profile_fields()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if auth.uid() is not null and not public.is_admin()
     and (new.role <> old.role or new.is_blocked <> old.is_blocked) then
    raise exception 'Sem permissão para alterar role ou is_blocked';
  end if;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.submit_game_result(p_match_id uuid, p_night_id integer, p_score integer, p_tasks_completed integer, p_survived boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_player_id uuid := auth.uid();
    v_night_number integer;
    v_next_night integer;
    v_highest_unlocked integer;
    v_completed_nights integer;
    v_score_id bigint;
    v_existing public.scores%ROWTYPE;

    v_min_scores integer[] :=
        ARRAY[0, 100, 200, 300, 450, 600, 800, 1000, 1250];

    v_max_scores integer[] :=
        ARRAY[0, 390, 710, 1020, 1260, 1490, 1650, 1810, 1970];

BEGIN

    -- Confirmar autenticação.
    IF v_player_id IS NULL THEN
        RAISE EXCEPTION 'Jogador não autenticado.';
    END IF;

    -- Impedir jogadores bloqueados.
    IF NOT EXISTS (
        SELECT 1
        FROM public.profiles
        WHERE id = v_player_id
        AND is_blocked = false
    ) THEN
        RAISE EXCEPTION 'Jogador inexistente ou bloqueado.';
    END IF;

    -- Validar parâmetros.
    IF p_match_id IS NULL
        OR p_night_id IS NULL
        OR p_score IS NULL
        OR p_tasks_completed IS NULL
        OR p_survived IS NULL THEN

        RAISE EXCEPTION 'Resultado incompleto.';
    END IF;

    -- Validar número de tarefas.
    IF p_tasks_completed < 0
        OR p_tasks_completed > 8 THEN

        RAISE EXCEPTION 'Número de tarefas inválido.';
    END IF;

    -- Validar pontuação de acordo com as tarefas.
    IF p_score < v_min_scores[p_tasks_completed + 1]
        OR p_score > v_max_scores[p_tasks_completed + 1] THEN

        RAISE EXCEPTION 'Pontuação inválida.';
    END IF;

    -- Confirmar existência da noite.
    SELECT number
    INTO v_night_number
    FROM public.nights
    WHERE id = p_night_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Noite inexistente.';
    END IF;

    -- Criar progresso inicial, caso ainda não exista.
    INSERT INTO public.player_progress (
        player_id,
        highest_unlocked_night,
        completed_nights
    )
    VALUES (
        v_player_id,
        1,
        0
    )
    ON CONFLICT (player_id) DO NOTHING;

    -- Consultar e bloquear temporariamente o progresso.
    SELECT
        highest_unlocked_night,
        completed_nights
    INTO
        v_highest_unlocked,
        v_completed_nights
    FROM public.player_progress
    WHERE player_id = v_player_id
    FOR UPDATE;

    -- Verificar se a partida já foi registada.
    SELECT *
    INTO v_existing
    FROM public.scores
    WHERE player_id = v_player_id
    AND match_id = p_match_id;

    IF FOUND THEN

        IF v_existing.night_id <> p_night_id
            OR v_existing.score <> p_score
            OR v_existing.tasks_completed <> p_tasks_completed
            OR v_existing.survived <> p_survived THEN

            RAISE EXCEPTION
                'Identificador de partida já utilizado.';
        END IF;

        RETURN jsonb_build_object(
            'success', true,
            'already_saved', true,
            'score_id', v_existing.id,
            'highest_unlocked_night', v_highest_unlocked,
            'completed_nights', v_completed_nights
        );
    END IF;

    -- Impedir jogar noites bloqueadas.
    IF v_night_number > v_highest_unlocked THEN
        RAISE EXCEPTION 'Esta noite ainda está bloqueada.';
    END IF;

    -- Guardar resultado da partida.
    INSERT INTO public.scores (
        match_id,
        player_id,
        night_id,
        score,
        tasks_completed,
        survived
    )
    VALUES (
        p_match_id,
        v_player_id,
        p_night_id,
        p_score,
        p_tasks_completed,
        p_survived
    )
    RETURNING id INTO v_score_id;

    -- Atualizar progresso apenas em caso de vitória.
    IF p_survived THEN

        SELECT MIN(number)
        INTO v_next_night
        FROM public.nights
        WHERE number > v_night_number;

        UPDATE public.player_progress
        SET
            highest_unlocked_night = GREATEST(
                highest_unlocked_night,
                COALESCE(v_next_night, v_night_number)
            ),
            completed_nights = GREATEST(
                completed_nights,
                v_night_number
            ),
            updated_at = now()
        WHERE player_id = v_player_id
        RETURNING
            highest_unlocked_night,
            completed_nights
        INTO
            v_highest_unlocked,
            v_completed_nights;

    END IF;

    -- Devolver confirmação ao Flutter.
    RETURN jsonb_build_object(
        'success', true,
        'already_saved', false,
        'score_id', v_score_id,
        'score', p_score,
        'tasks_completed', p_tasks_completed,
        'survived', p_survived,
        'highest_unlocked_night', v_highest_unlocked,
        'completed_nights', v_completed_nights
    );

END;
$function$;
