CREATE OR REPLACE PACKAGE BODY XXOOREDO_PEOPLE_APPS_TEST AS

    -- =================================================================
    -- GetAheadApproversDependentUpdate
    -- AME ahead approvers for "NMTC Employee adding Marital Status/
    -- Dependents" — groups PQH_ROLE:19013 and PQH_ROLE:31013.
    -- No input parameters. Cursor opened on success path only;
    -- caller guards with p_recordset%ISOPEN.
    -- =================================================================
    PROCEDURE GetAheadApproversDependentUpdate (
        x_return_status  OUT NOCOPY VARCHAR2,
        x_msg_data       OUT NOCOPY VARCHAR2,
        p_recordset      OUT NOCOPY SYS_REFCURSOR
    )
    IS
    BEGIN
        x_return_status := fnd_api.g_ret_sts_success;   -- 'S'
        x_msg_data      := NULL;

        OPEN p_recordset FOR
            SELECT DISTINCT
                   aag.approval_group_id,
                   wr.display_name,
                   agm.parameter
            FROM   ame_action_usages           aau
            JOIN   ame_actions                 aa
                   ON TO_CHAR(aa.action_id) = TO_CHAR(aau.action_id)
            JOIN   ame_approval_group_members  agm
                   ON TO_CHAR(agm.approval_group_id) = aa.parameter
            JOIN   ame_approval_groups         aag
                   ON aag.approval_group_id = agm.approval_group_id
            LEFT JOIN wf_roles                 wr
                   ON TO_CHAR(agm.orig_system_id) = TO_CHAR(wr.orig_system_id)
            WHERE  agm.parameter IN ('PQH_ROLE:19013', 'PQH_ROLE:31013')
            AND    aau.rule_id IN
                       (SELECT rule_id
                        FROM   ame_rules
                        WHERE  description LIKE '%NMTC Employee adding Marital Status/ Dependents')
            ORDER BY agm.parameter;

    EXCEPTION
        WHEN OTHERS THEN
            IF p_recordset%ISOPEN THEN
                CLOSE p_recordset;
            END IF;
            x_return_status := fnd_api.g_ret_sts_error;  -- 'E'
            x_msg_data      := SUBSTR(
                                   'GetAheadApproversDependentUpdate failed: '
                                   || SQLERRM
                                   || ' | ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE,
                                   1, 2000);
    END GetAheadApproversDependentUpdate;

    -- =================================================================
    -- GetAheadApproversBasicDetailsUpdate
    -- Same rule, restricted to group PQH_ROLE:19013.
    -- No input parameters. Cursor opened on success path only;
    -- caller guards with p_recordset%ISOPEN.
    -- =================================================================
    PROCEDURE GetAheadApproversBasicDetailsUpdate (
        x_return_status  OUT NOCOPY VARCHAR2,
        x_msg_data       OUT NOCOPY VARCHAR2,
        p_recordset      OUT NOCOPY SYS_REFCURSOR
    )
    IS
    BEGIN
        x_return_status := fnd_api.g_ret_sts_success;   -- 'S'
        x_msg_data      := NULL;

        OPEN p_recordset FOR
            SELECT DISTINCT
                   aag.approval_group_id,
                   wr.display_name,
                   agm.parameter
            FROM   ame_action_usages           aau
            JOIN   ame_actions                 aa
                   ON TO_CHAR(aa.action_id) = TO_CHAR(aau.action_id)
            JOIN   ame_approval_group_members  agm
                   ON TO_CHAR(agm.approval_group_id) = aa.parameter
            JOIN   ame_approval_groups         aag
                   ON aag.approval_group_id = agm.approval_group_id
            LEFT JOIN wf_roles                 wr
                   ON TO_CHAR(agm.orig_system_id) = TO_CHAR(wr.orig_system_id)
            WHERE  agm.parameter IN ('PQH_ROLE:19013')
            AND    aau.rule_id IN
                       (SELECT rule_id
                        FROM   ame_rules
                        WHERE  description LIKE '%NMTC Employee adding Marital Status/ Dependents')
            ORDER BY agm.parameter;

    EXCEPTION
        WHEN OTHERS THEN
            IF p_recordset%ISOPEN THEN
                CLOSE p_recordset;
            END IF;
            x_return_status := fnd_api.g_ret_sts_error;  -- 'E'
            x_msg_data      := SUBSTR(
                                   'GetAheadApproversBasicDetailsUpdate failed: '
                                   || SQLERRM
                                   || ' | ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE,
                                   1, 2000);
    END GetAheadApproversBasicDetailsUpdate;

END XXOOREDO_PEOPLE_APPS_TEST;