create or replace PACKAGE BODY XXOOREDO_PEOPLE_APPS_EXT AS

  PROCEDURE GetEmergencyContact (
      p_emp_num         IN  VARCHAR2 DEFAULT NULL,
      p_email           IN  VARCHAR2 DEFAULT NULL,
      p_username        IN  VARCHAR2 DEFAULT NULL,
      x_return_status   OUT VARCHAR2,
      x_msg_data        OUT VARCHAR2,
      p_recordset       OUT SYS_REFCURSOR
  ) AS
 
      l_person_id   per_all_people_f.person_id%TYPE;
 
  BEGIN
      x_return_status := 'S';
      x_msg_data      := NULL;
 
      ------------------------------------------------------------------
      -- STEP 1 : Validate input - at least one identifier required
      ------------------------------------------------------------------
      IF p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL THEN
          x_return_status := 'E';
          x_msg_data      := 'At least one of p_emp_num, p_email or '
                          || 'p_username must be provided.';
          RETURN;
      END IF;
 
      ------------------------------------------------------------------
      -- STEP 2 : Resolve employee person_id
      --          (package-standard identification pattern)
      ------------------------------------------------------------------
      BEGIN
          SELECT ppf.person_id
          INTO   l_person_id
          FROM   per_all_people_f ppf
          WHERE  TRUNC(SYSDATE) BETWEEN ppf.effective_start_date
                                    AND ppf.effective_end_date
          AND    (   (p_emp_num  IS NOT NULL AND ppf.employee_number = p_emp_num)
                  OR (p_email    IS NOT NULL AND UPPER(ppf.email_address) = UPPER(p_email))
                  OR (p_username IS NOT NULL AND ppf.person_id =
                         (SELECT fu.employee_id
                          FROM   fnd_user fu
                          WHERE  fu.user_name = UPPER(p_username)
                          AND    ROWNUM = 1))
                 )
          AND    ROWNUM = 1;
 
      EXCEPTION
          WHEN NO_DATA_FOUND THEN
              x_return_status := 'E';
              x_msg_data      := 'No active employee found for the supplied '
                              || 'identifier(s).';
              RETURN;
      END;
 
      ------------------------------------------------------------------
      -- STEP 3 : Open cursor - contacts with DEPENDENT_FLAG = 'N'
      --          (emergency contacts, per requirement)
      ------------------------------------------------------------------
      OPEN p_recordset FOR
          SELECT pcr.contact_relationship_id,
                 con.person_id              AS contact_person_id,
                 con.full_name              AS contact_full_name,
                 con.first_name             AS contact_first_name,
                 con.last_name              AS contact_last_name,
                 con.title                  AS contact_title,
                 con.sex                    AS contact_gender,
                 TO_CHAR(con.date_of_birth,'DD-MON-YYYY')
                                            AS contact_date_of_birth,
                 con.national_identifier    AS contact_civil_id,
                 pcr.contact_type,
                 flv.meaning                AS relationship,
                 pcr.primary_contact_flag,
                 pcr.dependent_flag,
                 pcr.beneficiary_flag,
                 pcr.personal_flag,
                 TO_CHAR(pcr.date_start,'DD-MON-YYYY')
                                            AS relationship_start_date,
                 TO_CHAR(pcr.date_end,  'DD-MON-YYYY')
                                            AS relationship_end_date,
                 -- Phone numbers of the contact person
                 (SELECT ph.phone_number
                  FROM   per_phones ph
                  WHERE  ph.parent_id  = con.person_id
                  AND    ph.parent_table = 'PER_ALL_PEOPLE_F'
                  AND    ph.phone_type = 'M'                 -- Mobile
                  AND    TRUNC(SYSDATE) BETWEEN NVL(ph.date_from,TRUNC(SYSDATE))
                                            AND NVL(ph.date_to,  TRUNC(SYSDATE))
                  AND    ROWNUM = 1)        AS contact_mobile,
                 (SELECT ph.phone_number
                  FROM   per_phones ph
                  WHERE  ph.parent_id  = con.person_id
                  AND    ph.parent_table = 'PER_ALL_PEOPLE_F'
                  AND    ph.phone_type IN ('H1','H')          -- Home
                  AND    TRUNC(SYSDATE) BETWEEN NVL(ph.date_from,TRUNC(SYSDATE))
                                            AND NVL(ph.date_to,  TRUNC(SYSDATE))
                  AND    ROWNUM = 1)        AS contact_home_phone,
                 con.email_address          AS contact_email
          FROM   per_contact_relationships pcr,
                 per_all_people_f          con,
                 fnd_lookup_values         flv
          WHERE  pcr.person_id          = l_person_id
          AND    pcr.contact_person_id  = con.person_id
          AND    TRUNC(SYSDATE) BETWEEN con.effective_start_date
                                    AND con.effective_end_date
          AND    NVL(pcr.dependent_flag,'N') = 'N'        -- << emergency contacts
          AND    TRUNC(SYSDATE) BETWEEN NVL(pcr.date_start,TRUNC(SYSDATE))
                                    AND NVL(pcr.date_end,  TRUNC(SYSDATE))
          AND    flv.lookup_type (+)  = 'CONTACT'
          AND    flv.lookup_code (+)  = pcr.contact_type
          AND    flv.language    (+)  = 'US'
          AND    NVL(flv.enabled_flag,'Y') = 'Y'
          and    pcr.CONTACT_PERSON_ID in (select CONTACT_PERSON_ID from per_contact_relationships where pcr.person_id = l_person_id and contact_type='EMRG')
          and    pcr.contact_type != 'EMRG'
          ORDER  BY pcr.primary_contact_flag DESC NULLS LAST,
                    con.full_name;
 
  EXCEPTION
      WHEN OTHERS THEN
          x_return_status := 'U';
          x_msg_data      := 'Unexpected error in GetEmergencyContact: '
                          || SQLERRM;
          IF p_recordset%ISOPEN THEN
              CLOSE p_recordset;
          END IF;
  END GetEmergencyContact;
  
  
  /* -------------------------------------------------------------------------
   PRIVATE PROCEDURE : EmergencyContactNotif
   Description       : Mirrors XXOOREDO_PEOPLE_APPS.DependentNotif (which is
                       body-private and therefore not callable from this
                       package). Sends the submitter-FYI + approver
                       notifications and populates wf_item_activity_statuses
                       for the HRSSA workflow item.
 
                       Identical behaviour to DependentNotif - only the
                       PROCESS_DISPLAY_NAME label differs.
   ------------------------------------------------------------------------- */
 
PROCEDURE EmergencyContactNotif (
    p_item_key           IN  VARCHAR2,
    p_username           IN  VARCHAR2,
    p_display_name       IN  VARCHAR2,
    p_forward_to_role    IN  VARCHAR2,
    p_transaction_id     IN  NUMBER,
    x_first_notif_id     OUT NUMBER
)
IS
    l_nid                   NUMBER;
    l_act_id_fwd            NUMBER := 176980;
    l_act_id_appr           NUMBER := 176954;
    l_context_fwd           VARCHAR2(200);
    l_context_appr          VARCHAR2(200);
    l_group_nid             NUMBER;
    l_first_approver_nid    NUMBER;
    l_notification_id       NUMBER;
    l_username              VARCHAR2(100);
    l_forward_to_role_local VARCHAR2(320);
BEGIN
    l_username              := p_username;
    l_forward_to_role_local := p_forward_to_role;
 
    --------------------------------------------------------
    -- Build context
    --------------------------------------------------------
    l_context_fwd  := 'HRSSA:' || p_item_key || ':' || l_act_id_fwd;
    l_context_appr := 'HRSSA:' || p_item_key || ':' || l_act_id_appr;
 
    --------------------------------------------------------
    -- 1. Submitter FYI Notification
    --------------------------------------------------------
    l_nid := WF_NOTIFICATION.SEND(
                 role     => p_username,
                 msg_type => 'HRSSA',
                 msg_name => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
             );
 
    BEGIN
        WF_NOTIFICATION.SETATTRTEXT(l_nid, 'PROCESS_DISPLAY_NAME',
            'Personal Information - Emergency Contacts');
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
 
    BEGIN
        WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FORWARD_TO_DISPLAY_NAME', 'HRG Roles');
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
 
    BEGIN
        WF_NOTIFICATION.SETATTRNUMBER(l_nid, 'TRANSACTION_ID', p_transaction_id);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
 
    UPDATE wf_notifications
    SET    callback           = 'WF_ENGINE.CB',
           context            = l_context_fwd,
           original_recipient = p_username,
           from_user          = 'SYSADMIN',
           to_user            = p_display_name,
           from_role          = 'SYSADMIN',
           item_key           = p_item_key,
           due_date           = SYSDATE + 365,
           end_date           = NULL,
           status             = 'OPEN'
    WHERE  notification_id = l_nid;
 
    l_notification_id := l_nid;
    x_first_notif_id  := l_nid;
 
    --------------------------------------------------------
    -- 2. Approver Notifications
    --------------------------------------------------------
    l_first_approver_nid := NULL;
    l_group_nid          := NULL;
 
    FOR r IN (
        SELECT wu.name, wu.display_name
        FROM   wf_user_roles ur,
               wf_users wu
        WHERE  ur.role_name = p_forward_to_role
        AND    ur.partition_id NOT IN (9,8,7,6,4)
        AND    wu.name = ur.user_name
        AND    wu.status = 'ACTIVE'
        ORDER BY wu.display_name
    )
    LOOP
        l_nid := WF_NOTIFICATION.SEND(
                     role     => r.name,
                     msg_type => 'HRSSA',
                     msg_name => 'HR_EMBED_RN_NTF_APPR_MSG'
                 );
 
        IF l_first_approver_nid IS NULL THEN
            l_first_approver_nid := l_nid;
            l_group_nid          := l_nid;
        END IF;
 
        BEGIN
            WF_NOTIFICATION.SETATTRTEXT(l_nid, 'CREATOR_PERSON_DISPLAY_NAME', p_display_name);
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
 
        BEGIN
            WF_NOTIFICATION.SETATTRNUMBER(l_nid, 'TRANSACTION_ID', p_transaction_id);
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
 
        BEGIN
            WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FORWARD_TO_USERNAME', p_forward_to_role);
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
 
        BEGIN
            WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FROM_ROLE', p_username);
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
 
        UPDATE wf_notifications
        SET    group_id           = l_group_nid,
               callback           = 'WF_ENGINE.CB',
               context            = l_context_appr,
               original_recipient = r.name,
               from_user          = p_display_name,
               to_user            = r.display_name,
               from_role          = p_username,
               item_key           = p_item_key,
               due_date           = SYSDATE + 365,
               end_date           = NULL,
               status             = 'OPEN'
        WHERE  notification_id = l_nid;
 
    END LOOP;
 
    --------------------------------------------------------
    -- 3. Activity Status population (identical to Dependent flow)
    --------------------------------------------------------
    BEGIN
        DELETE FROM wf_item_activity_statuses WHERE item_key = p_item_key;
 
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 43533,  'ACTIVE',    NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 56);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176916, 'COMPLETE',  'EQ',                 NULL,                    NULL,              SYSDATE, SYSDATE, 23);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176954, 'NOTIFIED',  NULL,                 l_forward_to_role_local, l_group_nid,       SYSDATE, SYSDATE, 29);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176968, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 27);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176971, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 21);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176980, 'COMPLETE',  NULL,                 l_username,              l_notification_id, SYSDATE, SYSDATE, 25);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180783, 'ACTIVE',    NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 20);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180787, 'COMPLETE',  'APPROVAL',           NULL,                    NULL,              SYSDATE, SYSDATE, 18);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180791, 'COMPLETE',  'N',                  NULL,                    NULL,              SYSDATE, SYSDATE, 16);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180796, 'COMPLETE',  'Y',                  NULL,                    NULL,              SYSDATE, SYSDATE, 14);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180798, 'COMPLETE',  'F',                  NULL,                    NULL,              SYSDATE, SYSDATE, 12);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180800, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 10);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183170, 'COMPLETE',  'RESUBMIT',           NULL,                    NULL,              SYSDATE, SYSDATE, 59);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183172, 'COMPLETE',  'HR_NEXT',            NULL,                    NULL,              SYSDATE, SYSDATE, 66);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183176, 'ACTIVE',    NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE,  9);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183177, 'COMPLETE',  'HR_ADD_CONTACTS',    NULL,                    NULL,              SYSDATE, SYSDATE, 63);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183180, 'ACTIVE',    NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 69);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183184, 'COMPLETE',  'SUCCESS',            NULL,                    NULL,              SYSDATE, SYSDATE, 61);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183188, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 57);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183740, 'NOTIFIED',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 32);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183748, 'COMPLETE',  'Y',                  NULL,                    NULL,              SYSDATE, SYSDATE,  2);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183756, 'COMPLETE',  'NEXT',               NULL,                    NULL,              SYSDATE, SYSDATE,  7);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183764, 'COMPLETE',  'NEXT',               NULL,                    NULL,              SYSDATE, SYSDATE,  4);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183768, 'COMPLETE',  'HR_NEXT',            NULL,                    NULL,              SYSDATE, SYSDATE, 74);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183776, 'COMPLETE',  'NEXT',               NULL,                    NULL,              SYSDATE, SYSDATE, 77);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183778, 'COMPLETE',  'HR_ADD_UPD_CONTACT', NULL,                    NULL,              SYSDATE, SYSDATE, 72);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183788, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 70);
 
        COMMIT;
    END;
 
    COMMIT;
 
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END EmergencyContactNotif;
 
 
/* -------------------------------------------------------------------------
   PROCEDURE : UpdateEmergencyContact
   ------------------------------------------------------------------------- */
 
PROCEDURE UpdateEmergencyContact (
    p_emp_num             IN  VARCHAR2 DEFAULT NULL,
    p_email               IN  VARCHAR2 DEFAULT NULL,
    p_username            IN  VARCHAR2 DEFAULT NULL,
    p_contact_person_id   IN  NUMBER,                    -- emergency contact's person_id (REQUIRED)
    p_first_name          IN  VARCHAR2,
    p_last_name           IN  VARCHAR2,
    p_gender              IN  VARCHAR2,
    p_date_of_birth       IN  DATE,
    p_relationship        IN  VARCHAR2,
    p_start_date          IN  DATE,
    p_civil_id            IN  VARCHAR2 DEFAULT NULL,
    p_cid_expiry_date     IN  DATE     DEFAULT NULL,
    p_title               IN  VARCHAR2 DEFAULT NULL,
    p_primary_flag        IN  VARCHAR2,                  -- NEW: 'Y' / 'N'
    p_mobile_number       IN  VARCHAR2,
    p_document_id         IN  NUMBER,
    x_return_status       OUT VARCHAR2,
    x_msg_data            OUT VARCHAR2,
    p_recordset           OUT SYS_REFCURSOR
)
IS
    l_person_id           NUMBER;
    l_assignment_id       NUMBER;
    l_business_group_id   NUMBER;
    l_org_id              NUMBER;
    l_transaction_id      NUMBER;
    l_item_key            VARCHAR2(200);
    l_step_id             NUMBER;
    l_activity_id         NUMBER := 183768;
    l_notification_id     NUMBER;
    l_username            VARCHAR2(100);
    l_user_id             NUMBER;
    l_resp_id             NUMBER;
    l_resp_appl_id        NUMBER;
    l_display_name        VARCHAR2(240);
    l_localization_code   VARCHAR2(10);
    l_forward_to_role     VARCHAR2(320) := 'PQH_ROLE:19013';
    l_primary_flag_norm   VARCHAR2(1);
 
    -- ----------------------------------------------------------------
    -- Nested: insert a transaction value row
    -- ----------------------------------------------------------------
    PROCEDURE insert_value (
        p_name     IN VARCHAR2,
        p_datatype IN VARCHAR2,
        p_varchar2 IN VARCHAR2 DEFAULT NULL,
        p_number   IN NUMBER   DEFAULT NULL,
        p_date     IN DATE     DEFAULT NULL
    ) IS
    BEGIN
        INSERT INTO hr_api_transaction_values (
            transaction_value_id,
            transaction_step_id,
            datatype,
            name,
            varchar2_value,
            number_value,
            date_value,
            original_varchar2_value,
            original_number_value,
            original_date_value,
            created_by,
            creation_date,
            last_update_date,
            last_updated_by,
            last_update_login
        )
        VALUES (
            hr_api_transaction_values_s.NEXTVAL,
            l_step_id,
            p_datatype,
            p_name,
            p_varchar2,
            p_number,
            p_date,
            p_varchar2,
            p_number,
            p_date,
            l_user_id,
            SYSDATE,
            SYSDATE,
            l_user_id,
            fnd_global.login_id
        );
    END insert_value;
 
    -- ----------------------------------------------------------------
    -- Nested: set a VARCHAR2 workflow item attribute
    -- ----------------------------------------------------------------
    PROCEDURE set_attr (
        p_attr_name  IN VARCHAR2,
        p_attr_value IN VARCHAR2
    ) IS
    BEGIN
        WF_ENGINE.SETITEMATTRTEXT(
            itemtype => 'HRSSA',
            itemkey  => l_item_key,
            aname    => p_attr_name,
            avalue   => p_attr_value
        );
    EXCEPTION WHEN OTHERS THEN NULL;
    END set_attr;
 
    -- ----------------------------------------------------------------
    -- Nested: set a NUMBER workflow item attribute
    -- ----------------------------------------------------------------
    PROCEDURE set_attr_num (
        p_attr_name  IN VARCHAR2,
        p_attr_value IN NUMBER
    ) IS
    BEGIN
        WF_ENGINE.SETITEMATTRNUMBER(
            itemtype => 'HRSSA',
            itemkey  => l_item_key,
            aname    => p_attr_name,
            avalue   => p_attr_value
        );
    EXCEPTION WHEN OTHERS THEN NULL;
    END set_attr_num;
 
BEGIN
    x_return_status := 'E';
    x_msg_data      := NULL;
 
    ------------------------------------------------------------
    -- 0. Normalise primary flag
    ------------------------------------------------------------
    l_primary_flag_norm := UPPER(NVL(SUBSTR(TRIM(p_primary_flag), 1, 1), 'N'));
    IF l_primary_flag_norm NOT IN ('Y', 'N') THEN
        l_primary_flag_norm := 'N';
    END IF;
 
    ------------------------------------------------------------
    -- 1. Resolve Username
    ------------------------------------------------------------
    BEGIN
        SELECT user_name
        INTO   l_username
        FROM (
            SELECT fu.user_name, 1 AS priority
            FROM   fnd_user fu
            WHERE  p_username IS NOT NULL
            AND    fu.user_name = p_username
 
            UNION ALL
 
            SELECT fu.user_name, 2 AS priority
            FROM   fnd_user fu
                   JOIN per_all_people_f papf
                     ON fu.employee_id = papf.person_id
            WHERE  p_username IS NULL
            AND    p_emp_num  IS NOT NULL
            AND    papf.employee_number = p_emp_num
            AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
 
            UNION ALL
 
            SELECT fu.user_name, 3 AS priority
            FROM   fnd_user fu
            WHERE  p_username IS NULL
            AND    p_emp_num  IS NULL
            AND    p_email    IS NOT NULL
            AND    UPPER(fu.email_address) = UPPER(p_email)
        )
        ORDER BY priority
        FETCH FIRST 1 ROW ONLY;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN l_username := 'SYSADMIN';
    END;
 
    IF l_username IS NULL THEN
        l_username := 'SYSADMIN';
    END IF;
 
    ------------------------------------------------------------
    -- 2. Employee Details
    ------------------------------------------------------------
    BEGIN
        SELECT papf.person_id,
               papf.business_group_id,
               paaf.assignment_id,
               paaf.organization_id
        INTO   l_person_id, l_business_group_id,
               l_assignment_id, l_org_id
        FROM   per_all_people_f      papf,
               per_all_assignments_f paaf
        WHERE  papf.person_id       = paaf.person_id
        AND    papf.employee_number = p_emp_num
        AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND    SYSDATE BETWEEN paaf.effective_start_date AND paaf.effective_end_date
        AND    paaf.primary_flag    = 'Y'
        AND    paaf.assignment_type = 'E';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'Employee not found for emp_num: ' || p_emp_num;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;
 
    ------------------------------------------------------------
    -- 3. Display Name
    ------------------------------------------------------------
    BEGIN
        SELECT full_name
        INTO   l_display_name
        FROM   per_all_people_f
        WHERE  person_id = l_person_id
        AND    SYSDATE BETWEEN effective_start_date AND effective_end_date;
    EXCEPTION WHEN OTHERS THEN l_display_name := l_username;
    END;
 
    ------------------------------------------------------------
    -- 4. Localization Code
    ------------------------------------------------------------
    BEGIN
        SELECT NVL(legislation_code, 'US')
        INTO   l_localization_code
        FROM   per_business_groups
        WHERE  business_group_id = l_business_group_id;
    EXCEPTION WHEN OTHERS THEN l_localization_code := 'US';
    END;
 
    ------------------------------------------------------------
    -- 5. FND User ID
    ------------------------------------------------------------
    BEGIN
        SELECT user_id
        INTO   l_user_id
        FROM   fnd_user
        WHERE  user_name = l_username
        AND    ROWNUM    = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'FND User not found: ' || l_username;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;
 
    ------------------------------------------------------------
    -- 6. HRMS Responsibility
    ------------------------------------------------------------
    BEGIN
        SELECT fr.responsibility_id,
               fr.application_id
        INTO   l_resp_id, l_resp_appl_id
        FROM   fnd_user_resp_groups_direct furg,
               fnd_responsibility          fr
        WHERE  furg.user_id                       = l_user_id
        AND    furg.responsibility_id             = fr.responsibility_id
        AND    furg.responsibility_application_id = fr.application_id
        AND    fr.application_id                  = 800
        AND    SYSDATE BETWEEN NVL(furg.start_date, SYSDATE - 1)
                           AND NVL(furg.end_date,   SYSDATE + 1)
        AND    ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            BEGIN
                SELECT responsibility_id, application_id
                INTO   l_resp_id, l_resp_appl_id
                FROM   fnd_responsibility
                WHERE  application_id = 800
                AND    ROWNUM         = 1;
            EXCEPTION
                WHEN OTHERS THEN
                    l_resp_id      := 20003;
                    l_resp_appl_id := 800;
            END;
    END;
 
    ------------------------------------------------------------
    -- 7. Initialize FND + Org Context
    ------------------------------------------------------------
    fnd_global.apps_initialize(
        user_id      => l_user_id,
        resp_id      => l_resp_id,
        resp_appl_id => l_resp_appl_id
    );
 
    BEGIN
        DBMS_APPLICATION_INFO.set_client_info(l_org_id);
        MO_GLOBAL.set_policy_context('S', l_org_id);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
 
    ------------------------------------------------------------
    -- 8. Item Key
    ------------------------------------------------------------
    SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL
    INTO   l_item_key
    FROM   DUAL;
 
    ------------------------------------------------------------
    -- 9. Transaction header
    ------------------------------------------------------------
    SELECT hr_api_transactions_s.NEXTVAL
    INTO   l_transaction_id
    FROM   dual;
 
    INSERT INTO hr_api_transactions (
        transaction_id,
        item_key,
        TRANSACTION_PRIVILEGE,
        process_name,
        status,
        creator_person_id,
        creation_date,
        item_type,
        SECTION_DISPLAY_NAME,
        FUNCTION_ID,
        TRANSACTION_REF_TABLE,
        TRANSACTION_REF_ID,
        TRANSACTION_TYPE,
        ASSIGNMENT_ID,
        API_ADDTNL_INFO,
        SELECTED_PERSON_ID,
        TRANSACTION_EFFECTIVE_DATE
    )
    VALUES (
        l_transaction_id,
        l_item_key,
        'PRIVATE',
        'HR_PERSONAL_INFO_JSP_PRC',
        'Y',
        l_person_id,
        SYSDATE,
        'HRSSA',
        'Emergency Contacts',                       -- changed
        1003065,
        'HR_API_TRANSACTIONS',
        l_transaction_id,
        'UPDATE',
        l_assignment_id,
        'EMRG_UPD_CONT',                            -- changed
        l_person_id,
        SYSDATE
    );
 
    ------------------------------------------------------------
    -- 10. Transaction Step
    ------------------------------------------------------------
    INSERT INTO hr_api_transaction_steps (
        transaction_step_id,
        transaction_id,
        api_name,
        processing_order,
        item_type,
        item_key,
        activity_id,
        creator_person_id,
        OBJECT_VERSION_NUMBER
    )
    VALUES (
        hr_api_transaction_steps_s.NEXTVAL,
        l_transaction_id,
        'HR_PROCESS_CONTACT_SS.PROCESS_UPDATE_CONTACT_API',
        3,
        'HRSSA',
        l_item_key,
        l_activity_id,
        l_person_id,
        '1'
    )
    RETURNING transaction_step_id INTO l_step_id;
 
    ------------------------------------------------------------
    -- 11. Transaction Values
    ------------------------------------------------------------
 
    -- Action
    insert_value('P_ACTION', 'VARCHAR2', 'UPDATE', NULL, NULL);
 
    -- Flags
    insert_value('P_BONDHOLDER_FLAG',             'VARCHAR2', 'N', NULL, NULL);
    insert_value('P_CREATE_MIRROR_FLAG',          'VARCHAR2', 'Y', NULL, NULL);
    insert_value('P_RLTD_PER_RSDS_W_DSGNTR_FLAG', 'VARCHAR2', 'Y', NULL, NULL);
 
    -- Date
    insert_value('P_DATE_START', 'DATE', NULL, NULL, p_start_date);
 
    -- Mirror
    insert_value('P_MIRROR_CONT_ATTRIBUTE1', 'VARCHAR2', '2028/04/06 00:00:00', NULL, NULL);
    insert_value('P_MIRROR_TYPE',            'VARCHAR2', 'P',                   NULL, NULL);
 
    -- Review
    insert_value('P_REVIEW_ACTID', 'NUMBER', NULL, 183768, NULL);
 
    -- Core identifiers
    insert_value('P_PERSON_ID',         'NUMBER',   NULL, l_person_id,         NULL);
    insert_value('P_BUSINESS_GROUP_ID', 'NUMBER',   NULL, l_business_group_id, NULL);
    insert_value('P_ASSIGNMENT_ID',     'NUMBER',   NULL, l_assignment_id,     NULL);
    insert_value('P_ITEM_KEY',          'VARCHAR2', l_item_key, NULL,           NULL);
    insert_value('P_ITEM_TYPE',         'VARCHAR2', 'HRSSA',    NULL,           NULL);
 
    -- Emergency contact operation labels
    insert_value('P_CONTACT_OPERATION',    'VARCHAR2', 'EMRG_UPD_CONT',  NULL, NULL);
    insert_value('P_PROCESS_SECTION_NAME', 'VARCHAR2', 'UPDATE_CONTACT', NULL, NULL);
    insert_value('P_REVIEW_PROC_CALL',     'VARCHAR2', 'HrContacts',     NULL, NULL);
 
    -- Target record to update
    insert_value('P_CONTACT_PERSON_ID', 'NUMBER', NULL, p_contact_person_id, NULL);
 
    -- Person details
    insert_value('P_FIRST_NAME',           'VARCHAR2', p_first_name,   NULL, NULL);
    insert_value('P_LAST_NAME',            'VARCHAR2', p_last_name,    NULL, NULL);
    insert_value('P_CONTACT_TYPE',         'VARCHAR2', p_relationship, NULL, NULL);
    insert_value('P_SEX',                  'VARCHAR2', p_gender,       NULL, NULL);
    insert_value('P_TITLE',                'VARCHAR2', p_title,        NULL, NULL);
    insert_value('P_THIRD_PARTY_PAY_FLAG', 'VARCHAR2', 'N',            NULL, NULL);
    insert_value('P_MOBILE_NUMBER',           'VARCHAR2', p_mobile_number,   NULL, NULL);
 
    -- Dates
    insert_value('P_DATE_OF_BIRTH', 'DATE', NULL, NULL, p_date_of_birth);
    insert_value('P_START_DATE',    'DATE', NULL, NULL, p_start_date);
 
    -- Flags (Emergency Contact pattern)
    insert_value('P_CONTACT_SET',          'VARCHAR2', '1',                 NULL, NULL);
    insert_value('P_CONT_REC_CHANGED',     'VARCHAR2', 'CHANGED',           NULL, NULL);
    insert_value('P_PERSONAL_FLAG',        'VARCHAR2', 'Y',                 NULL, NULL);
    insert_value('P_IS_DPDNT_BNF',         'VARCHAR2', 'No',                NULL, NULL);   -- emergency: No
    insert_value('P_IS_EMERGENCY_CONTACT', 'VARCHAR2', 'Yes',               NULL, NULL);   -- emergency: Yes
    insert_value('P_PRIMARY_CONTACT_FLAG', 'VARCHAR2', l_primary_flag_norm, NULL, NULL);   -- NEW: driven by p_primary_flag
    insert_value('P_BENEFICIARY_FLAG',     'VARCHAR2', 'N',                 NULL, NULL);
    insert_value('P_DEPENDENT_FLAG',       'VARCHAR2', 'N',                 NULL, NULL);
    insert_value('P_DOCUMENT_ID',          'VARCHAR2', p_document_id,       NULL, NULL);
    insert_value('P_WORKFLOW_TYPE',        'VARCHAR2', 'Update Emergency Contact', NULL, NULL);
 
    -- Optional fields
    IF p_civil_id IS NOT NULL THEN
        insert_value('P_NATIONAL_IDENTIFIER', 'VARCHAR2', p_civil_id, NULL, NULL);
    END IF;
 
    IF p_cid_expiry_date IS NOT NULL THEN
        insert_value('P_CONT_ATTRIBUTE1', 'VARCHAR2',
                     TO_CHAR(p_cid_expiry_date, 'YYYY/MM/DD HH24:MI:SS'), NULL, NULL);
    END IF;
 
    -- Audit linkage
    insert_value('P_LOGIN_PERSON_ID', 'NUMBER', NULL, l_person_id,   NULL);
    insert_value('P_PERSON_TYPE_ID',  'NUMBER', NULL, 49,            NULL);
    insert_value('P_ACTIVITY_ID',     'NUMBER', NULL, l_activity_id, NULL);
    insert_value('P_REVIEW_ACTID',    'NUMBER', NULL, l_activity_id, NULL);
 
    ------------------------------------------------------------
    -- 12. Create Workflow Process
    ------------------------------------------------------------
    WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');
 
    ------------------------------------------------------------
    -- 13. Set Workflow Attributes
    ------------------------------------------------------------
    set_attr('APPROVAL_CREATOR_DISPLAY_NAME',   'Ahmed Ellotf');
    set_attr('APPROVAL_CREATOR_USERNAME',       'AHAMDY');
 
    set_attr('APPROVAL_GENERIC_URL',
        'JSP:/OA_HTML/OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&NtfId=-&#NID-' ||
        '&retainAM=Y&OAFunc=HR_PERINFO_SS');
 
    set_attr('COMMON_ATTRIBUTE_FOR_MESSAGES',   'OA.jsp');
    set_attr('IMG_VIEW_ACTION',                 '/OA_HTML/');
    set_attr('OTA_SKIP_REVIEW_PAGE',            'NO');
 
    set_attr('USER_NAME',                       'AHAMDY');
    set_attr('CREATOR_PERSON_USERNAME',         'AHAMDY');
    set_attr('CURRENT_PERSON_USERNAME',         'AHAMDY');
    set_attr('CREATOR_PERSON_DISPLAY_NAME',     'Ahmed Ellotf');
    set_attr('CURRENT_PERSON_DISPLAY_NAME',     'Ahmed Ellotf');
 
    set_attr('FORWARD_FROM_USERNAME',           'AHAMDY');
    set_attr('FORWARD_FROM_DISPLAY_NAME',       'Ahmed Ellotf');
 
    set_attr('FORWARD_TO_USERNAME',             'PQH_ROLE:19013');
    set_attr('FORWARD_TO_DISPLAY_NAME',         'HRG Roles');
    set_attr('FORWARD_TO_USER',                 'to HRG Roles');
 
    set_attr('HR_AME_APP_ID_ATTR',              '800');
    set_attr('HR_AME_TRAN_TYPE_ATTR',           'SSHRMS');
    set_attr('HR_RUNTIME_APPROVAL_REQ_FLAG',    'YES_DYNAMIC');
    set_attr('HR_APPROVAL_PRC_VERSION',         'V5');
    set_attr('HR_APR_NAME_ATTR',                'PQH_ROLE:19013');
 
    set_attr('HR_APPR_LIST_CLEAR_ON_REJECT',    'Y');
    set_attr('HR_APPR_NTF_ON_REJ_REQD',         'N');
    set_attr('HR_BLOCK_ATTR',                   'Y');
 
    set_attr('ON_SUBMIT_NTF_MSG_ATTR',          'HR_EMBED_NTF_ONSUBMIT_FWD_MSG1');
    set_attr('ON_APPROVAL_NTF_MSG_ATTR',        'HR_NOTIFY_ONAPPR_FWD_MSG1');
    set_attr('FYI_NTF_DETAILS',                 'Y');
    set_attr('HR_REVIEW_TEMPLATE_RN_ATTR',      'HR_REVIEWRN_NTF');
 
    set_attr('PROCESS_NAME',                    'HR_PERSONAL_INFO_JSP_PRC');
    set_attr('PROCESS_DISPLAY_NAME',
        'Personal Information - Emergency Contacts');               -- changed
    set_attr('PROCESS_ORDER_STRING',
        '%183177%1%183172%2%183768%3%183776%4%183764%5%');
    set_attr_num('HR_FIRST_ACTIVITY_ID',        183177);
    set_attr('HR_TRANS_PROCESS_DISPLAY_NAME',
        'plsql:hr_workflow_ss.getProcessDisplayName/&#NID');
    set_attr('PRC_MULTIPLE_FOR_APPROVALS',      'IGNORE');
    set_attr('PERFORMER',                       'SYSADMIN');
    set_attr('ENROLL_IN_CLASS_APPROVAL_MODE',   'SELF_BOOKING');
 
    set_attr('HR_OAF_NAVIGATION_ATTR',          'Y');
    set_attr('HR_OAF_EDIT_URL_ATTR',            'PQH_SS_EFFDATE');
    set_attr('HR_OAF_RFC_URL_ATTR',
        'JSP:/OA_HTML/OA.jsp?page=/oracle/apps/pqh/selfservice' ||
        '/workflow/webui/ReturnForCorrPG&retainAM=Y&NtfId=-&#NID-');
    set_attr('HR_GENERIC_URL_REDIRECT',
        'OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&OAFunc=HR_PERINFO_SS');
    set_attr('HR_PERZ_FUNCTION_NAME_ATTR',      'HR_PERINFO_SS');
    set_attr('HR_QUICK_FUNCTION',               'No');
    set_attr('HR_VIEW_PENDING',                 'N');
    set_attr('HR_EDA_MODE',                     'N');
 
    set_attr('HR_PERZ_LOCALIZATION_CODE_ATTR',  'KW');
    set_attr('HR_PERZ_ORGANIZATION_ID_ATTR',    '21');
 
    set_attr('HR_SECTION_DISPLAY_NAME',         'Emergency Contacts');   -- changed
    set_attr('HR_REVIEW_HEADER_STYLE',          'PER_HEADER');
    set_attr('HR_PERINFO_PROCESS_SECTION',      'CONTACTS');
    set_attr('HR_PERINFO_ACTION_TYPE',          'ADD_OR_UPDATE');
    set_attr('HR_SELECTED_PERSON_TYPE_ATTR',    'E');
 
    set_attr('TRANSACTION_PRIVILEGE',           'PRIVATE');
    set_attr('HR_RESTRICT_EDIT_ATTR',           'N');
    set_attr('HR_RESTRICT_RFC_ATTR',            'N');
    set_attr('HR_CUSTOM_RETURN_FOR_CORR',       'N');
    set_attr('HR_TERM_SUP_FLAG',                'N');
 
    set_attr('SAVE_ATTACHMENT',                 'Y');
    set_attr('SAVE_FOR_LATER',                  'N');
    set_attr('HR_SALARY_BASIS_CHANGE_TOKEN',    'Salary Basis Change');
    set_attr('HR_CCMGR_COST_CENTER_LIST',
        'plsqlclob:hr_ccmgr_ss.get_noaccess_list/&CURRENT_PERSON_ID');
    set_attr('HR_DEPT_EMAIL',                   'TEC2579KQ');
 
    set_attr('TRAN_SUBMIT',                     'Y');
 
    set_attr('P_CALLED_FROM',                   'HR_PERINFO_SS');
    set_attr('P_EFFECTIVE_DATE',                TO_CHAR(SYSDATE, 'YYYY-MM-DD'));
    set_attr('P_ASSIGNMENT_ID',                 TO_CHAR(l_assignment_id));
 
    set_attr('HR_NTF_ATTACHMENTS_ATTR',
        'FND:entity=PQH_SS_ATTACHMENT&pk1name=TransactionId&pk1value='
        || TO_CHAR(l_transaction_id));
 
    set_attr('HR_ADDITIONAL_JSP_PARAMS_ATTR',
        '&pPersonId=' || TO_CHAR(l_person_id) ||
        '&pProcessName=HR_PERSONAL_INFO_JSP_PRC' ||
        '&pItemType=HRSSA&pCalledFrom=HR_PERINFO_SS&pEffectiveDate=');
 
    -- Block A: Core Transaction Linkage
    set_attr_num('TRANSACTION_ID',        l_transaction_id);
    set_attr_num('CURRENT_PERSON_ID',     l_person_id);
    set_attr_num('CURRENT_ASSIGNMENT_ID', l_assignment_id);
 
    -- Block B: HR_APR_* Approval Routing
    set_attr('HR_APR_ORIG_SYSTEM_ATTR',   'PQH_ROLE');
    set_attr('HR_APR_ITEM_CLASS_ATTR',    'header');
    set_attr_num('HR_APR_ITEM_ID_ATTR',   l_transaction_id);
    set_attr('HR_APR_AUTHORITY_ATTR',     'Y');
    set_attr('HR_APR_CATEGORY_ATTR',      'A');
    set_attr('HR_APR_DISPLAY_NAME_ATTR',  'HRG Roles');
    set_attr('HR_APR_SOURCE_ATTR',        '11032');
    set_attr('HR_APR_API_INSERTION_ATTR', 'N');
 
    -- Block C: FORWARD_TO Origin System
    set_attr('FORWARD_TO_ORIG_SYS_ATTR',    'PQH_ROLE');
    set_attr('FORWARD_TO_ITEM_CLASS_ATTR',  'header');
    set_attr_num('FORWARD_TO_ITEM_ID_ATTR', l_transaction_id);
    set_attr('FORWARD_FROM_ORIG_SYS_ATTR',  'PER');
 
    -- Block D: Process Behaviour
    set_attr('HR_NEW_TRANSACTION',
             'TIMEOUT ^ APPROVETWICE ^ HR_TRANS_MONITOR');
    set_attr('HR_PARALLEL_ATTR',         'SERIAL');
    set_attr_num('HR_AME_APP_ID_ATTR',   800);
 
    -- Block E: Mail Query placeholder
    BEGIN
        WF_ENGINE.SETITEMATTRTEXT(
            itemtype => 'HRSSA',
            itemkey  => l_item_key,
            aname    => '.MAIL_QUERY',
            avalue   => NULL
        );
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
 
    COMMIT;
 
    ------------------------------------------------------------
    -- 14. Start Workflow
    ------------------------------------------------------------
    WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);
 
    ------------------------------------------------------------
    -- 15. Notifications
    ------------------------------------------------------------
    BEGIN
        EmergencyContactNotif(
            p_item_key        => l_item_key,
            p_username        => l_username,
            p_display_name    => l_username,
            p_forward_to_role => l_forward_to_role,
            p_transaction_id  => l_transaction_id,
            x_first_notif_id  => l_notification_id
        );
    END;
 
    ------------------------------------------------------------
    -- 16. Return
    ------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT l_transaction_id  AS transaction_id,
               l_item_key        AS item_key,
               l_notification_id AS notification_id,
               'SUCCESS'         AS status,
               'Emergency contact update request submitted successfully' AS message
        FROM DUAL;
 
    x_return_status := 'S';
    x_msg_data      := 'SUCCESS';
 
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        x_msg_data      := SQLERRM;
        x_return_status := 'E';
        OPEN p_recordset FOR
            SELECT NULL        AS transaction_id,
                   NULL        AS item_key,
                   NULL        AS notification_id,
                   'ERROR'     AS status,
                   x_msg_data  AS message
            FROM DUAL;
END UpdateEmergencyContact;


 /* -------------------------------------------------------------------------
   PRIVATE PROCEDURE : MyDocumentNotif
   Mirror of DependentNotif - PROCESS_DISPLAY_NAME label set for Documents.
   ------------------------------------------------------------------------- */

PROCEDURE MyDocumentNotif (
    p_item_key           IN  VARCHAR2,
    p_username           IN  VARCHAR2,
    p_display_name       IN  VARCHAR2,
    p_forward_to_role    IN  VARCHAR2,
    p_transaction_id     IN  NUMBER,
    x_first_notif_id     OUT NUMBER
)
IS
    l_nid                   NUMBER;
    l_act_id_fwd            NUMBER := 176980;
    l_act_id_appr           NUMBER := 176954;
    l_context_fwd           VARCHAR2(200);
    l_context_appr          VARCHAR2(200);
    l_group_nid             NUMBER;
    l_first_approver_nid    NUMBER;
    l_notification_id       NUMBER;
    l_username              VARCHAR2(100);
    l_forward_to_role_local VARCHAR2(320);
BEGIN
    l_username              := p_username;
    l_forward_to_role_local := p_forward_to_role;

    l_context_fwd  := 'HRSSA:' || p_item_key || ':' || l_act_id_fwd;
    l_context_appr := 'HRSSA:' || p_item_key || ':' || l_act_id_appr;

    --------------------------------------------------------
    -- 1. Submitter FYI Notification
    --------------------------------------------------------
    l_nid := WF_NOTIFICATION.SEND(
                 role     => p_username,
                 msg_type => 'HRSSA',
                 msg_name => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
             );

    BEGIN
        WF_NOTIFICATION.SETATTRTEXT(l_nid, 'PROCESS_DISPLAY_NAME',
            'Personal Information - Document Information');
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    BEGIN
        WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FORWARD_TO_DISPLAY_NAME', 'HRG Roles');
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    BEGIN
        WF_NOTIFICATION.SETATTRNUMBER(l_nid, 'TRANSACTION_ID', p_transaction_id);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    UPDATE wf_notifications
    SET    callback           = 'WF_ENGINE.CB',
           context            = l_context_fwd,
           original_recipient = p_username,
           from_user          = 'SYSADMIN',
           to_user            = p_display_name,
           from_role          = 'SYSADMIN',
           item_key           = p_item_key,
           due_date           = SYSDATE + 365,
           end_date           = NULL,
           status             = 'OPEN'
    WHERE  notification_id = l_nid;

    l_notification_id := l_nid;
    x_first_notif_id  := l_nid;

    --------------------------------------------------------
    -- 2. Approver Notifications
    --------------------------------------------------------
    l_first_approver_nid := NULL;
    l_group_nid          := NULL;

    FOR r IN (
        SELECT wu.name, wu.display_name
        FROM   wf_user_roles ur,
               wf_users wu
        WHERE  ur.role_name = p_forward_to_role
        AND    ur.partition_id NOT IN (9,8,7,6,4)
        AND    wu.name = ur.user_name
        AND    wu.status = 'ACTIVE'
        ORDER BY wu.display_name
    )
    LOOP
        l_nid := WF_NOTIFICATION.SEND(
                     role     => r.name,
                     msg_type => 'HRSSA',
                     msg_name => 'HR_EMBED_RN_NTF_APPR_MSG'
                 );

        IF l_first_approver_nid IS NULL THEN
            l_first_approver_nid := l_nid;
            l_group_nid          := l_nid;
        END IF;

        BEGIN
            WF_NOTIFICATION.SETATTRTEXT(l_nid, 'CREATOR_PERSON_DISPLAY_NAME', p_display_name);
        EXCEPTION WHEN OTHERS THEN NULL;
        END;

        BEGIN
            WF_NOTIFICATION.SETATTRNUMBER(l_nid, 'TRANSACTION_ID', p_transaction_id);
        EXCEPTION WHEN OTHERS THEN NULL;
        END;

        BEGIN
            WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FORWARD_TO_USERNAME', p_forward_to_role);
        EXCEPTION WHEN OTHERS THEN NULL;
        END;

        BEGIN
            WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FROM_ROLE', p_username);
        EXCEPTION WHEN OTHERS THEN NULL;
        END;

        UPDATE wf_notifications
        SET    group_id           = l_group_nid,
               callback           = 'WF_ENGINE.CB',
               context            = l_context_appr,
               original_recipient = r.name,
               from_user          = p_display_name,
               to_user            = r.display_name,
               from_role          = p_username,
               item_key           = p_item_key,
               due_date           = SYSDATE + 365,
               end_date           = NULL,
               status             = 'OPEN'
        WHERE  notification_id = l_nid;

    END LOOP;

    --------------------------------------------------------
    -- 3. Activity Status population
    --------------------------------------------------------
    BEGIN
        DELETE FROM wf_item_activity_statuses WHERE item_key = p_item_key;

        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 43533,  'ACTIVE',    NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 56);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176916, 'COMPLETE',  'EQ',                 NULL,                    NULL,              SYSDATE, SYSDATE, 23);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176954, 'NOTIFIED',  NULL,                 l_forward_to_role_local, l_group_nid,       SYSDATE, SYSDATE, 29);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176968, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 27);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176971, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 21);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176980, 'COMPLETE',  NULL,                 l_username,              l_notification_id, SYSDATE, SYSDATE, 25);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180783, 'ACTIVE',    NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 20);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180787, 'COMPLETE',  'APPROVAL',           NULL,                    NULL,              SYSDATE, SYSDATE, 18);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180791, 'COMPLETE',  'N',                  NULL,                    NULL,              SYSDATE, SYSDATE, 16);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180796, 'COMPLETE',  'Y',                  NULL,                    NULL,              SYSDATE, SYSDATE, 14);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180798, 'COMPLETE',  'F',                  NULL,                    NULL,              SYSDATE, SYSDATE, 12);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180800, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 10);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183170, 'COMPLETE',  'RESUBMIT',           NULL,                    NULL,              SYSDATE, SYSDATE, 59);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183172, 'COMPLETE',  'HR_NEXT',            NULL,                    NULL,              SYSDATE, SYSDATE, 66);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183176, 'ACTIVE',    NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE,  9);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183177, 'COMPLETE',  'HR_ADD_CONTACTS',    NULL,                    NULL,              SYSDATE, SYSDATE, 63);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183180, 'ACTIVE',    NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 69);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183184, 'COMPLETE',  'SUCCESS',            NULL,                    NULL,              SYSDATE, SYSDATE, 61);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183188, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 57);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183740, 'NOTIFIED',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 32);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183748, 'COMPLETE',  'Y',                  NULL,                    NULL,              SYSDATE, SYSDATE,  2);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183756, 'COMPLETE',  'NEXT',               NULL,                    NULL,              SYSDATE, SYSDATE,  7);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183764, 'COMPLETE',  'NEXT',               NULL,                    NULL,              SYSDATE, SYSDATE,  4);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183768, 'COMPLETE',  'HR_NEXT',            NULL,                    NULL,              SYSDATE, SYSDATE, 74);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183776, 'COMPLETE',  'NEXT',               NULL,                    NULL,              SYSDATE, SYSDATE, 77);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183778, 'COMPLETE',  'HR_ADD_UPD_CONTACT', NULL,                    NULL,              SYSDATE, SYSDATE, 72);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183788, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 70);

        COMMIT;
    END;

    COMMIT;

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END MyDocumentNotif;


/* -------------------------------------------------------------------------
   PROCEDURE : AddDocumentRecord
   ------------------------------------------------------------------------- */

PROCEDURE AddDocumentRecord (
    p_emp_num            IN  VARCHAR2 DEFAULT NULL,
    p_email              IN  VARCHAR2 DEFAULT NULL,
    p_username           IN  VARCHAR2 DEFAULT NULL,
    x_return_status      OUT VARCHAR2,
    x_msg_data           OUT VARCHAR2,
    p_recordset          OUT SYS_REFCURSOR,
    p_country            IN  VARCHAR2 DEFAULT NULL,
    p_document_type_id   IN  NUMBER,
    p_valid_from         IN  DATE,
    p_valid_to           IN  DATE     DEFAULT NULL,
    p_document_number    IN  VARCHAR2,
    p_issued_by          IN  VARCHAR2 DEFAULT NULL,
    p_issued_date        IN  DATE     DEFAULT NULL,
    p_issued_at          IN  VARCHAR2 DEFAULT NULL,
    p_issuing_authority  IN  VARCHAR2 DEFAULT NULL,
    p_document_id        IN  VARCHAR2
)
IS
    l_person_id         NUMBER;
    l_assignment_id     NUMBER;
    l_business_group_id NUMBER;
    l_org_id            NUMBER;
    l_transaction_id    NUMBER;
    l_item_key          VARCHAR2(200);
    l_step_id           NUMBER;
    l_activity_id       NUMBER := 183768;
    l_notification_id   NUMBER;
    l_username          VARCHAR2(100);
    l_user_id           NUMBER;
    l_resp_id           NUMBER;
    l_resp_appl_id      NUMBER;
    l_display_name      VARCHAR2(240);
    l_localization_code VARCHAR2(10);
    l_forward_to_role   VARCHAR2(320) := 'PQH_ROLE:19013';

    l_doc_type          VARCHAR2(240);
    l_cat_code          VARCHAR2(150);
    l_cat_name          VARCHAR2(240);
    l_sub_cat_code      VARCHAR2(150);
    l_sub_cat_name      VARCHAR2(240);
    l_doc_legislation   VARCHAR2(30);
    l_country           VARCHAR2(30);

    PROCEDURE insert_value (
        p_name     IN VARCHAR2,
        p_datatype IN VARCHAR2,
        p_varchar2 IN VARCHAR2 DEFAULT NULL,
        p_number   IN NUMBER   DEFAULT NULL,
        p_date     IN DATE     DEFAULT NULL
    ) IS
    BEGIN
        INSERT INTO hr_api_transaction_values (
            transaction_value_id, transaction_step_id, datatype, name,
            varchar2_value, number_value, date_value,
            original_varchar2_value, original_number_value, original_date_value,
            created_by, creation_date, last_update_date, last_updated_by, last_update_login
        )
        VALUES (
            hr_api_transaction_values_s.NEXTVAL, l_step_id, p_datatype, p_name,
            p_varchar2, p_number, p_date,
            p_varchar2, p_number, p_date,
            l_user_id, SYSDATE, SYSDATE, l_user_id, fnd_global.login_id
        );
    END insert_value;

    PROCEDURE set_attr (p_attr_name IN VARCHAR2, p_attr_value IN VARCHAR2) IS
    BEGIN
        WF_ENGINE.SETITEMATTRTEXT('HRSSA', l_item_key, p_attr_name, p_attr_value);
    EXCEPTION WHEN OTHERS THEN NULL;
    END set_attr;

    PROCEDURE set_attr_num (p_attr_name IN VARCHAR2, p_attr_value IN NUMBER) IS
    BEGIN
        WF_ENGINE.SETITEMATTRNUMBER('HRSSA', l_item_key, p_attr_name, p_attr_value);
    EXCEPTION WHEN OTHERS THEN NULL;
    END set_attr_num;

BEGIN
    x_return_status := 'E';
    x_msg_data      := NULL;

    ------------------------------------------------------------
    -- 0. Mandatory-field validation
    ------------------------------------------------------------
    IF p_document_type_id IS NULL THEN
        x_msg_data := 'Document Type Id is mandatory';
        OPEN p_recordset FOR
            SELECT NULL AS transaction_id, NULL AS item_key,
                   NULL AS notification_id, 'ERROR' AS status,
                   x_msg_data AS message FROM DUAL;
        RETURN;
    END IF;

    IF p_document_number IS NULL THEN
        x_msg_data := 'Document Number is mandatory';
        OPEN p_recordset FOR
            SELECT NULL AS transaction_id, NULL AS item_key,
                   NULL AS notification_id, 'ERROR' AS status,
                   x_msg_data AS message FROM DUAL;
        RETURN;
    END IF;

    ------------------------------------------------------------
    -- 0b. Resolve the document type from HR_DOCUMENT_TYPES_V
    ------------------------------------------------------------
    BEGIN
        SELECT document_type, category_code, category_name,
               sub_category_code, sub_category_name, legislation_code
        INTO   l_doc_type, l_cat_code, l_cat_name,
               l_sub_cat_code, l_sub_cat_name, l_doc_legislation
        FROM   hr_document_types_v
        WHERE  document_type_id = p_document_type_id
        AND    ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'Invalid Document Type Id: ' || p_document_type_id;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;

    l_country := NVL(p_country, NVL(l_doc_legislation, 'KW'));

    ------------------------------------------------------------
    -- 1. Resolve Username
    ------------------------------------------------------------
    BEGIN
        SELECT user_name
        INTO   l_username
        FROM (
            SELECT fu.user_name, 1 AS priority
            FROM   fnd_user fu
            WHERE  p_username IS NOT NULL AND fu.user_name = p_username
            UNION ALL
            SELECT fu.user_name, 2 AS priority
            FROM   fnd_user fu JOIN per_all_people_f papf ON fu.employee_id = papf.person_id
            WHERE  p_username IS NULL AND p_emp_num IS NOT NULL
            AND    papf.employee_number = p_emp_num
            AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
            UNION ALL
            SELECT fu.user_name, 3 AS priority
            FROM   fnd_user fu
            WHERE  p_username IS NULL AND p_emp_num IS NULL AND p_email IS NOT NULL
            AND    UPPER(fu.email_address) = UPPER(p_email)
        )
        ORDER BY priority
        FETCH FIRST 1 ROW ONLY;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN l_username := 'SYSADMIN';
    END;

    IF l_username IS NULL THEN l_username := 'SYSADMIN'; END IF;

    ------------------------------------------------------------
    -- 2. Employee Details
    ------------------------------------------------------------
    BEGIN
        SELECT papf.person_id, papf.business_group_id,
               paaf.assignment_id, paaf.organization_id
        INTO   l_person_id, l_business_group_id, l_assignment_id, l_org_id
        FROM   per_all_people_f papf, per_all_assignments_f paaf
        WHERE  papf.person_id = paaf.person_id
        AND    papf.employee_number = p_emp_num
        AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND    SYSDATE BETWEEN paaf.effective_start_date AND paaf.effective_end_date
        AND    paaf.primary_flag = 'Y' AND paaf.assignment_type = 'E';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'Employee not found for emp_num: ' || p_emp_num;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;

    ------------------------------------------------------------
    -- 3. Display Name
    ------------------------------------------------------------
    BEGIN
        SELECT full_name INTO l_display_name
        FROM   per_all_people_f
        WHERE  person_id = l_person_id
        AND    SYSDATE BETWEEN effective_start_date AND effective_end_date;
    EXCEPTION WHEN OTHERS THEN l_display_name := l_username;
    END;

    ------------------------------------------------------------
    -- 4. Localization Code
    ------------------------------------------------------------
    BEGIN
        SELECT NVL(legislation_code, 'US') INTO l_localization_code
        FROM   per_business_groups WHERE business_group_id = l_business_group_id;
    EXCEPTION WHEN OTHERS THEN l_localization_code := 'US';
    END;

    ------------------------------------------------------------
    -- 5. FND User ID
    ------------------------------------------------------------
    BEGIN
        SELECT user_id INTO l_user_id
        FROM   fnd_user WHERE user_name = l_username AND ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'FND User not found: ' || l_username;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;

    ------------------------------------------------------------
    -- 6. HRMS Responsibility
    ------------------------------------------------------------
    BEGIN
        SELECT fr.responsibility_id, fr.application_id
        INTO   l_resp_id, l_resp_appl_id
        FROM   fnd_user_resp_groups_direct furg, fnd_responsibility fr
        WHERE  furg.user_id = l_user_id
        AND    furg.responsibility_id = fr.responsibility_id
        AND    furg.responsibility_application_id = fr.application_id
        AND    fr.application_id = 800
        AND    SYSDATE BETWEEN NVL(furg.start_date, SYSDATE-1) AND NVL(furg.end_date, SYSDATE+1)
        AND    ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            BEGIN
                SELECT responsibility_id, application_id
                INTO   l_resp_id, l_resp_appl_id
                FROM   fnd_responsibility WHERE application_id = 800 AND ROWNUM = 1;
            EXCEPTION WHEN OTHERS THEN
                l_resp_id := 20003; l_resp_appl_id := 800;
            END;
    END;

    ------------------------------------------------------------
    -- 7. Init FND + Org Context
    ------------------------------------------------------------
    fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);
    BEGIN
        DBMS_APPLICATION_INFO.set_client_info(l_org_id);
        MO_GLOBAL.set_policy_context('S', l_org_id);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    ------------------------------------------------------------
    -- 8. Item Key
    ------------------------------------------------------------
    SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL INTO l_item_key FROM DUAL;

    ------------------------------------------------------------
    -- 9. Transaction header
    ------------------------------------------------------------
    SELECT hr_api_transactions_s.NEXTVAL INTO l_transaction_id FROM dual;

    INSERT INTO hr_api_transactions (
        transaction_id, item_key, TRANSACTION_PRIVILEGE, process_name, status,
        creator_person_id, creation_date, item_type, SECTION_DISPLAY_NAME,
        FUNCTION_ID, TRANSACTION_REF_TABLE, TRANSACTION_REF_ID, TRANSACTION_TYPE,
        ASSIGNMENT_ID, API_ADDTNL_INFO, SELECTED_PERSON_ID, TRANSACTION_EFFECTIVE_DATE
    )
    VALUES (
        l_transaction_id, l_item_key, 'PRIVATE', 'HR_PERSONAL_INFO_JSP_PRC', 'Y',
        l_person_id, SYSDATE, 'HRSSA', 'Document Information',
        1003065, 'HR_API_TRANSACTIONS', l_transaction_id, 'WF',
        l_assignment_id, 'DOC_CR_NEW', l_person_id, SYSDATE
    );

    ------------------------------------------------------------
    -- 10. Transaction Step
    ------------------------------------------------------------
    INSERT INTO hr_api_transaction_steps (
        transaction_step_id, transaction_id, api_name, processing_order,
        item_type, item_key, activity_id, creator_person_id, OBJECT_VERSION_NUMBER
    )
    VALUES (
        hr_api_transaction_steps_s.NEXTVAL, l_transaction_id,
        'HR_PROCESS_DOC_OF_RECORD_SS.PROCESS_DOR', 3,
        'HRSSA', l_item_key, l_activity_id, l_person_id, '1'
    )
    RETURNING transaction_step_id INTO l_step_id;

    ------------------------------------------------------------
    -- 11. Transaction Values
    ------------------------------------------------------------
    insert_value('P_ACTION', 'VARCHAR2', 'INSERT', NULL, NULL);

    insert_value('P_PERSON_ID',         'NUMBER',   NULL, l_person_id,         NULL);
    insert_value('P_BUSINESS_GROUP_ID', 'NUMBER',   NULL, l_business_group_id, NULL);
    insert_value('P_ASSIGNMENT_ID',     'NUMBER',   NULL, l_assignment_id,     NULL);
    insert_value('P_ITEM_KEY',          'VARCHAR2', l_item_key, NULL,          NULL);
    insert_value('P_ITEM_TYPE',         'VARCHAR2', 'HRSSA',    NULL,          NULL);

    insert_value('P_CONTACT_OPERATION',    'VARCHAR2', 'DOC_CR_NEW',      NULL, NULL);
    insert_value('P_PROCESS_SECTION_NAME', 'VARCHAR2', 'CREATE_DOCUMENT', NULL, NULL);
    insert_value('P_REVIEW_PROC_CALL',     'VARCHAR2', 'HrDocuments',     NULL, NULL);

    insert_value('P_COUNTRY',             'VARCHAR2', l_country,           NULL, NULL);
    insert_value('P_DOCUMENT_TYPE_ID',    'NUMBER',   NULL, p_document_type_id, NULL);
    insert_value('P_DOCUMENT_TYPE',       'VARCHAR2', l_doc_type,          NULL, NULL);
    insert_value('P_CATEGORY_CODE',       'VARCHAR2', l_cat_code,          NULL, NULL);
    insert_value('P_CATEGORY_NAME',       'VARCHAR2', l_cat_name,          NULL, NULL);
    insert_value('P_SUB_CATEGORY_CODE',   'VARCHAR2', l_sub_cat_code,      NULL, NULL);
    insert_value('P_SUB_CATEGORY_NAME',   'VARCHAR2', l_sub_cat_name,      NULL, NULL);
    insert_value('P_VALID_FROM',          'DATE',     NULL, NULL,          p_valid_from);
    insert_value('P_VALID_TO',            'DATE',     NULL, NULL,          p_valid_to);
    insert_value('P_DOCUMENT_NUMBER',     'VARCHAR2', p_document_number,   NULL, NULL);
    insert_value('P_ISSUED_BY',           'VARCHAR2', p_issued_by,         NULL, NULL);
    insert_value('P_ISSUED_DATE',         'DATE',     NULL, NULL,          p_issued_date);
    insert_value('P_ISSUED_AT',           'VARCHAR2', p_issued_at,         NULL, NULL);
    insert_value('P_ISSUING_AUTHORITY',   'VARCHAR2', p_issuing_authority, NULL, NULL);
    insert_value('P_DOCUMENT_ID',   'VARCHAR2', p_document_id, NULL, NULL);

    insert_value('P_WORKFLOW_TYPE',   'VARCHAR2', 'Add Document', NULL, NULL);
    insert_value('P_LOGIN_PERSON_ID', 'NUMBER',   NULL, l_person_id,   NULL);
    insert_value('P_ACTIVITY_ID',     'NUMBER',   NULL, l_activity_id, NULL);
    insert_value('P_REVIEW_ACTID',    'NUMBER',   NULL, l_activity_id, NULL);

    ------------------------------------------------------------
    -- 12. Create Workflow Process
    ------------------------------------------------------------
    WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');

    ------------------------------------------------------------
    -- 13. Workflow Attributes
    ------------------------------------------------------------
    set_attr('APPROVAL_CREATOR_DISPLAY_NAME',   l_display_name);
    set_attr('APPROVAL_CREATOR_USERNAME',       l_username);
    set_attr('APPROVAL_GENERIC_URL',
        'JSP:/OA_HTML/OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&NtfId=-&#NID-' ||
        '&retainAM=Y&OAFunc=HR_PERINFO_SS');
    set_attr('COMMON_ATTRIBUTE_FOR_MESSAGES',   'OA.jsp');
    set_attr('IMG_VIEW_ACTION',                 '/OA_HTML/');
    set_attr('OTA_SKIP_REVIEW_PAGE',            'NO');
    set_attr('USER_NAME',                       l_username);
    set_attr('CREATOR_PERSON_USERNAME',         l_username);
    set_attr('CURRENT_PERSON_USERNAME',         l_username);
    set_attr('CREATOR_PERSON_DISPLAY_NAME',     l_display_name);
    set_attr('CURRENT_PERSON_DISPLAY_NAME',     l_display_name);
    set_attr('FORWARD_FROM_USERNAME',           l_username);
    set_attr('FORWARD_FROM_DISPLAY_NAME',       l_display_name);
    set_attr('FORWARD_TO_USERNAME',             'PQH_ROLE:19013');
    set_attr('FORWARD_TO_DISPLAY_NAME',         'HRG Roles');
    set_attr('FORWARD_TO_USER',                 'to HRG Roles');
    set_attr('HR_AME_APP_ID_ATTR',              '800');
    set_attr('HR_AME_TRAN_TYPE_ATTR',           'SSHRMS');
    set_attr('HR_RUNTIME_APPROVAL_REQ_FLAG',    'YES_DYNAMIC');
    set_attr('HR_APPROVAL_PRC_VERSION',         'V5');
    set_attr('HR_APR_NAME_ATTR',                'PQH_ROLE:19013');
    set_attr('HR_APPR_LIST_CLEAR_ON_REJECT',    'Y');
    set_attr('HR_APPR_NTF_ON_REJ_REQD',         'N');
    set_attr('HR_BLOCK_ATTR',                   'Y');
    set_attr('ON_SUBMIT_NTF_MSG_ATTR',          'HR_EMBED_NTF_ONSUBMIT_FWD_MSG1');
    set_attr('ON_APPROVAL_NTF_MSG_ATTR',        'HR_NOTIFY_ONAPPR_FWD_MSG1');
    set_attr('FYI_NTF_DETAILS',                 'Y');
    set_attr('HR_REVIEW_TEMPLATE_RN_ATTR',      'HR_REVIEWRN_NTF');
    set_attr('PROCESS_NAME',                    'HR_PERSONAL_INFO_JSP_PRC');
    set_attr('PROCESS_DISPLAY_NAME',            'Personal Information - Document Information');
    set_attr('PROCESS_ORDER_STRING',
        '%183177%1%183172%2%183768%3%183776%4%183764%5%');
    set_attr_num('HR_FIRST_ACTIVITY_ID',        183177);
    set_attr('HR_TRANS_PROCESS_DISPLAY_NAME',
        'plsql:hr_workflow_ss.getProcessDisplayName/&#NID');
    set_attr('PRC_MULTIPLE_FOR_APPROVALS',      'IGNORE');
    set_attr('PERFORMER',                       'SYSADMIN');
    set_attr('ENROLL_IN_CLASS_APPROVAL_MODE',   'SELF_BOOKING');
    set_attr('HR_OAF_NAVIGATION_ATTR',          'Y');
    set_attr('HR_OAF_EDIT_URL_ATTR',            'PQH_SS_EFFDATE');
    set_attr('HR_OAF_RFC_URL_ATTR',
        'JSP:/OA_HTML/OA.jsp?page=/oracle/apps/pqh/selfservice' ||
        '/workflow/webui/ReturnForCorrPG&retainAM=Y&NtfId=-&#NID-');
    set_attr('HR_GENERIC_URL_REDIRECT',
        'OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&OAFunc=HR_PERINFO_SS');
    set_attr('HR_PERZ_FUNCTION_NAME_ATTR',      'HR_PERINFO_SS');
    set_attr('HR_QUICK_FUNCTION',               'No');
    set_attr('HR_VIEW_PENDING',                 'N');
    set_attr('HR_EDA_MODE',                     'N');
    set_attr('HR_PERZ_LOCALIZATION_CODE_ATTR',  'KW');
    set_attr('HR_PERZ_ORGANIZATION_ID_ATTR',    '21');
    set_attr('HR_SECTION_DISPLAY_NAME',         'Document Information');
    set_attr('HR_REVIEW_HEADER_STYLE',          'PER_HEADER');
    set_attr('HR_PERINFO_PROCESS_SECTION',      'CONTACTS');
    set_attr('HR_PERINFO_ACTION_TYPE',          'ADD_OR_UPDATE');
    set_attr('HR_SELECTED_PERSON_TYPE_ATTR',    'E');
    set_attr('TRANSACTION_PRIVILEGE',           'PRIVATE');
    set_attr('HR_RESTRICT_EDIT_ATTR',           'N');
    set_attr('HR_RESTRICT_RFC_ATTR',            'N');
    set_attr('HR_CUSTOM_RETURN_FOR_CORR',       'N');
    set_attr('HR_TERM_SUP_FLAG',                'N');
    set_attr('SAVE_ATTACHMENT',                 'Y');
    set_attr('SAVE_FOR_LATER',                  'N');
    set_attr('HR_SALARY_BASIS_CHANGE_TOKEN',    'Salary Basis Change');
    set_attr('HR_CCMGR_COST_CENTER_LIST',
        'plsqlclob:hr_ccmgr_ss.get_noaccess_list/&CURRENT_PERSON_ID');
    set_attr('HR_DEPT_EMAIL',                   'TEC2579KQ');
    set_attr('TRAN_SUBMIT',                     'Y');
    set_attr('P_CALLED_FROM',                   'HR_PERINFO_SS');
    set_attr('P_EFFECTIVE_DATE',                TO_CHAR(SYSDATE, 'YYYY-MM-DD'));
    set_attr('P_ASSIGNMENT_ID',                 TO_CHAR(l_assignment_id));
    set_attr('HR_NTF_ATTACHMENTS_ATTR',
        'FND:entity=PQH_SS_ATTACHMENT&pk1name=TransactionId&pk1value='
        || TO_CHAR(l_transaction_id));
    set_attr('HR_ADDITIONAL_JSP_PARAMS_ATTR',
        '&pPersonId=' || TO_CHAR(l_person_id) ||
        '&pProcessName=HR_PERSONAL_INFO_JSP_PRC' ||
        '&pItemType=HRSSA&pCalledFrom=HR_PERINFO_SS&pEffectiveDate=');

    set_attr_num('TRANSACTION_ID',        l_transaction_id);
    set_attr_num('CURRENT_PERSON_ID',     l_person_id);
    set_attr_num('CURRENT_ASSIGNMENT_ID', l_assignment_id);

    set_attr('HR_APR_ORIG_SYSTEM_ATTR',   'PQH_ROLE');
    set_attr('HR_APR_ITEM_CLASS_ATTR',    'header');
    set_attr_num('HR_APR_ITEM_ID_ATTR',   l_transaction_id);
    set_attr('HR_APR_AUTHORITY_ATTR',     'Y');
    set_attr('HR_APR_CATEGORY_ATTR',      'A');
    set_attr('HR_APR_DISPLAY_NAME_ATTR',  'HRG Roles');
    set_attr('HR_APR_SOURCE_ATTR',        '11032');
    set_attr('HR_APR_API_INSERTION_ATTR', 'N');

    set_attr('FORWARD_TO_ORIG_SYS_ATTR',    'PQH_ROLE');
    set_attr('FORWARD_TO_ITEM_CLASS_ATTR',  'header');
    set_attr_num('FORWARD_TO_ITEM_ID_ATTR', l_transaction_id);
    set_attr('FORWARD_FROM_ORIG_SYS_ATTR',  'PER');

    set_attr('HR_NEW_TRANSACTION', 'TIMEOUT ^ APPROVETWICE ^ HR_TRANS_MONITOR');
    set_attr('HR_PARALLEL_ATTR',         'SERIAL');
    set_attr_num('HR_AME_APP_ID_ATTR',   800);

    BEGIN
        WF_ENGINE.SETITEMATTRTEXT('HRSSA', l_item_key, '.MAIL_QUERY', NULL);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    COMMIT;

    ------------------------------------------------------------
    -- 14. Start Workflow
    ------------------------------------------------------------
    WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);

    ------------------------------------------------------------
    -- 15. Notifications
    ------------------------------------------------------------
    MyDocumentNotif(
        p_item_key        => l_item_key,
        p_username        => l_username,
        p_display_name    => l_display_name,
        p_forward_to_role => l_forward_to_role,
        p_transaction_id  => l_transaction_id,
        x_first_notif_id  => l_notification_id
    );

    ------------------------------------------------------------
    -- 16. Return
    ------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT l_transaction_id  AS transaction_id,
               l_item_key        AS item_key,
               l_notification_id AS notification_id,
               'SUCCESS'         AS status,
               'Document request submitted successfully' AS message
        FROM DUAL;

    x_return_status := 'S';
    x_msg_data      := 'SUCCESS';

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        x_msg_data      := SQLERRM;
        x_return_status := 'E';
        OPEN p_recordset FOR
            SELECT NULL AS transaction_id, NULL AS item_key,
                   NULL AS notification_id, 'ERROR' AS status,
                   x_msg_data AS message FROM DUAL;
END AddDocumentRecord;


/* -------------------------------------------------------------------------
   PROCEDURE : UpdateDocumentRecord
   ------------------------------------------------------------------------- */

PROCEDURE UpdateDocumentRecord (
    p_emp_num            IN  VARCHAR2 DEFAULT NULL,
    p_email              IN  VARCHAR2 DEFAULT NULL,
    p_username           IN  VARCHAR2 DEFAULT NULL,
    x_return_status      OUT VARCHAR2,
    x_msg_data           OUT VARCHAR2,
    p_recordset          OUT SYS_REFCURSOR,
    p_document_record_id   IN  NUMBER,
    p_country            IN  VARCHAR2 DEFAULT NULL,
    p_document_type_id   IN  NUMBER,
    p_valid_from         IN  DATE,
    p_valid_to           IN  DATE     DEFAULT NULL,
    p_document_number    IN  VARCHAR2,
    p_issued_by          IN  VARCHAR2 DEFAULT NULL,
    p_issued_date        IN  DATE     DEFAULT NULL,
    p_issued_at          IN  VARCHAR2 DEFAULT NULL,
    p_issuing_authority  IN  VARCHAR2 DEFAULT NULL,
    p_document_id        IN  VARCHAR2
)
IS
    l_person_id         NUMBER;
    l_assignment_id     NUMBER;
    l_business_group_id NUMBER;
    l_org_id            NUMBER;
    l_transaction_id    NUMBER;
    l_item_key          VARCHAR2(200);
    l_step_id           NUMBER;
    l_activity_id       NUMBER := 183768;
    l_notification_id   NUMBER;
    l_username          VARCHAR2(100);
    l_user_id           NUMBER;
    l_resp_id           NUMBER;
    l_resp_appl_id      NUMBER;
    l_display_name      VARCHAR2(240);
    l_localization_code VARCHAR2(10);
    l_forward_to_role   VARCHAR2(320) := 'PQH_ROLE:19013';

    l_doc_type          VARCHAR2(240);
    l_cat_code          VARCHAR2(150);
    l_cat_name          VARCHAR2(240);
    l_sub_cat_code      VARCHAR2(150);
    l_sub_cat_name      VARCHAR2(240);
    l_doc_legislation   VARCHAR2(30);
    l_country           VARCHAR2(30);

    PROCEDURE insert_value (
        p_name     IN VARCHAR2,
        p_datatype IN VARCHAR2,
        p_varchar2 IN VARCHAR2 DEFAULT NULL,
        p_number   IN NUMBER   DEFAULT NULL,
        p_date     IN DATE     DEFAULT NULL
    ) IS
    BEGIN
        INSERT INTO hr_api_transaction_values (
            transaction_value_id, transaction_step_id, datatype, name,
            varchar2_value, number_value, date_value,
            original_varchar2_value, original_number_value, original_date_value,
            created_by, creation_date, last_update_date, last_updated_by, last_update_login
        )
        VALUES (
            hr_api_transaction_values_s.NEXTVAL, l_step_id, p_datatype, p_name,
            p_varchar2, p_number, p_date,
            p_varchar2, p_number, p_date,
            l_user_id, SYSDATE, SYSDATE, l_user_id, fnd_global.login_id
        );
    END insert_value;

    PROCEDURE set_attr (p_attr_name IN VARCHAR2, p_attr_value IN VARCHAR2) IS
    BEGIN
        WF_ENGINE.SETITEMATTRTEXT('HRSSA', l_item_key, p_attr_name, p_attr_value);
    EXCEPTION WHEN OTHERS THEN NULL;
    END set_attr;

    PROCEDURE set_attr_num (p_attr_name IN VARCHAR2, p_attr_value IN NUMBER) IS
    BEGIN
        WF_ENGINE.SETITEMATTRNUMBER('HRSSA', l_item_key, p_attr_name, p_attr_value);
    EXCEPTION WHEN OTHERS THEN NULL;
    END set_attr_num;

BEGIN
    x_return_status := 'E';
    x_msg_data      := NULL;

    ------------------------------------------------------------
    -- 0. Mandatory-field validation
    ------------------------------------------------------------
    IF p_document_type_id IS NULL THEN
        x_msg_data := 'Document Type Id is mandatory';
        OPEN p_recordset FOR
            SELECT NULL AS transaction_id, NULL AS item_key,
                   NULL AS notification_id, 'ERROR' AS status,
                   x_msg_data AS message FROM DUAL;
        RETURN;
    END IF;

    IF p_document_number IS NULL THEN
        x_msg_data := 'Document Number is mandatory';
        OPEN p_recordset FOR
            SELECT NULL AS transaction_id, NULL AS item_key,
                   NULL AS notification_id, 'ERROR' AS status,
                   x_msg_data AS message FROM DUAL;
        RETURN;
    END IF;

    ------------------------------------------------------------
    -- 0b. Resolve the document type from HR_DOCUMENT_TYPES_V
    ------------------------------------------------------------
    BEGIN
        SELECT document_type, category_code, category_name,
               sub_category_code, sub_category_name, legislation_code
        INTO   l_doc_type, l_cat_code, l_cat_name,
               l_sub_cat_code, l_sub_cat_name, l_doc_legislation
        FROM   hr_document_types_v
        WHERE  document_type_id = p_document_type_id
        AND    ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'Invalid Document Type Id: ' || p_document_type_id;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;

    l_country := NVL(p_country, NVL(l_doc_legislation, 'KW'));

    ------------------------------------------------------------
    -- 1. Resolve Username
    ------------------------------------------------------------
    BEGIN
        SELECT user_name
        INTO   l_username
        FROM (
            SELECT fu.user_name, 1 AS priority
            FROM   fnd_user fu
            WHERE  p_username IS NOT NULL AND fu.user_name = p_username
            UNION ALL
            SELECT fu.user_name, 2 AS priority
            FROM   fnd_user fu JOIN per_all_people_f papf ON fu.employee_id = papf.person_id
            WHERE  p_username IS NULL AND p_emp_num IS NOT NULL
            AND    papf.employee_number = p_emp_num
            AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
            UNION ALL
            SELECT fu.user_name, 3 AS priority
            FROM   fnd_user fu
            WHERE  p_username IS NULL AND p_emp_num IS NULL AND p_email IS NOT NULL
            AND    UPPER(fu.email_address) = UPPER(p_email)
        )
        ORDER BY priority
        FETCH FIRST 1 ROW ONLY;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN l_username := 'SYSADMIN';
    END;

    IF l_username IS NULL THEN l_username := 'SYSADMIN'; END IF;

    ------------------------------------------------------------
    -- 2. Employee Details
    ------------------------------------------------------------
    BEGIN
        SELECT papf.person_id, papf.business_group_id,
               paaf.assignment_id, paaf.organization_id
        INTO   l_person_id, l_business_group_id, l_assignment_id, l_org_id
        FROM   per_all_people_f papf, per_all_assignments_f paaf
        WHERE  papf.person_id = paaf.person_id
        AND    papf.employee_number = p_emp_num
        AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND    SYSDATE BETWEEN paaf.effective_start_date AND paaf.effective_end_date
        AND    paaf.primary_flag = 'Y' AND paaf.assignment_type = 'E';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'Employee not found for emp_num: ' || p_emp_num;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;

    ------------------------------------------------------------
    -- 3. Display Name
    ------------------------------------------------------------
    BEGIN
        SELECT full_name INTO l_display_name
        FROM   per_all_people_f
        WHERE  person_id = l_person_id
        AND    SYSDATE BETWEEN effective_start_date AND effective_end_date;
    EXCEPTION WHEN OTHERS THEN l_display_name := l_username;
    END;

    ------------------------------------------------------------
    -- 4. Localization Code
    ------------------------------------------------------------
    BEGIN
        SELECT NVL(legislation_code, 'US') INTO l_localization_code
        FROM   per_business_groups WHERE business_group_id = l_business_group_id;
    EXCEPTION WHEN OTHERS THEN l_localization_code := 'US';
    END;

    ------------------------------------------------------------
    -- 5. FND User ID
    ------------------------------------------------------------
    BEGIN
        SELECT user_id INTO l_user_id
        FROM   fnd_user WHERE user_name = l_username AND ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'FND User not found: ' || l_username;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;

    ------------------------------------------------------------
    -- 6. HRMS Responsibility
    ------------------------------------------------------------
    BEGIN
        SELECT fr.responsibility_id, fr.application_id
        INTO   l_resp_id, l_resp_appl_id
        FROM   fnd_user_resp_groups_direct furg, fnd_responsibility fr
        WHERE  furg.user_id = l_user_id
        AND    furg.responsibility_id = fr.responsibility_id
        AND    furg.responsibility_application_id = fr.application_id
        AND    fr.application_id = 800
        AND    SYSDATE BETWEEN NVL(furg.start_date, SYSDATE-1) AND NVL(furg.end_date, SYSDATE+1)
        AND    ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            BEGIN
                SELECT responsibility_id, application_id
                INTO   l_resp_id, l_resp_appl_id
                FROM   fnd_responsibility WHERE application_id = 800 AND ROWNUM = 1;
            EXCEPTION WHEN OTHERS THEN
                l_resp_id := 20003; l_resp_appl_id := 800;
            END;
    END;

    ------------------------------------------------------------
    -- 7. Init FND + Org Context
    ------------------------------------------------------------
    fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);
    BEGIN
        DBMS_APPLICATION_INFO.set_client_info(l_org_id);
        MO_GLOBAL.set_policy_context('S', l_org_id);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    ------------------------------------------------------------
    -- 8. Item Key
    ------------------------------------------------------------
    SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL INTO l_item_key FROM DUAL;

    ------------------------------------------------------------
    -- 9. Transaction header
    ------------------------------------------------------------
    SELECT hr_api_transactions_s.NEXTVAL INTO l_transaction_id FROM dual;

    INSERT INTO hr_api_transactions (
        transaction_id, item_key, TRANSACTION_PRIVILEGE, process_name, status,
        creator_person_id, creation_date, item_type, SECTION_DISPLAY_NAME,
        FUNCTION_ID, TRANSACTION_REF_TABLE, TRANSACTION_REF_ID, TRANSACTION_TYPE,
        ASSIGNMENT_ID, API_ADDTNL_INFO, SELECTED_PERSON_ID, TRANSACTION_EFFECTIVE_DATE
    )
    VALUES (
        l_transaction_id, l_item_key, 'PRIVATE', 'HR_PERSONAL_INFO_JSP_PRC', 'Y',
        l_person_id, SYSDATE, 'HRSSA', 'Document Information',
        1003065, 'HR_API_TRANSACTIONS', l_transaction_id, 'WF',
        l_assignment_id, 'DOC_CR_NEW', l_person_id, SYSDATE
    );

    ------------------------------------------------------------
    -- 10. Transaction Step
    ------------------------------------------------------------
    INSERT INTO hr_api_transaction_steps (
        transaction_step_id, transaction_id, api_name, processing_order,
        item_type, item_key, activity_id, creator_person_id, OBJECT_VERSION_NUMBER
    )
    VALUES (
        hr_api_transaction_steps_s.NEXTVAL, l_transaction_id,
        'HR_PROCESS_DOC_OF_RECORD_SS.PROCESS_DOR', 3,
        'HRSSA', l_item_key, l_activity_id, l_person_id, '1'
    )
    RETURNING transaction_step_id INTO l_step_id;

    ------------------------------------------------------------
    -- 11. Transaction Values
    ------------------------------------------------------------
    insert_value('P_ACTION', 'VARCHAR2', 'INSERT', NULL, NULL);

    insert_value('P_PERSON_ID',         'NUMBER',   NULL, l_person_id,         NULL);
    insert_value('P_BUSINESS_GROUP_ID', 'NUMBER',   NULL, l_business_group_id, NULL);
    insert_value('P_ASSIGNMENT_ID',     'NUMBER',   NULL, l_assignment_id,     NULL);
    insert_value('P_ITEM_KEY',          'VARCHAR2', l_item_key, NULL,          NULL);
    insert_value('P_ITEM_TYPE',         'VARCHAR2', 'HRSSA',    NULL,          NULL);

    insert_value('P_CONTACT_OPERATION',    'VARCHAR2', 'DOC_CR_NEW',      NULL, NULL);
    insert_value('P_PROCESS_SECTION_NAME', 'VARCHAR2', 'CREATE_DOCUMENT', NULL, NULL);
    insert_value('P_REVIEW_PROC_CALL',     'VARCHAR2', 'HrDocuments',     NULL, NULL);

    insert_value('P_COUNTRY',             'VARCHAR2', l_country,           NULL, NULL);
    insert_value('P_DOCUMENT_TYPE_ID',    'NUMBER',   NULL, p_document_type_id, NULL);
    insert_value('P_DOCUMENT_TYPE',       'VARCHAR2', l_doc_type,          NULL, NULL);
    insert_value('P_CATEGORY_CODE',       'VARCHAR2', l_cat_code,          NULL, NULL);
    insert_value('P_CATEGORY_NAME',       'VARCHAR2', l_cat_name,          NULL, NULL);
    insert_value('P_SUB_CATEGORY_CODE',   'VARCHAR2', l_sub_cat_code,      NULL, NULL);
    insert_value('P_SUB_CATEGORY_NAME',   'VARCHAR2', l_sub_cat_name,      NULL, NULL);
    insert_value('P_VALID_FROM',          'DATE',     NULL, NULL,          p_valid_from);
    insert_value('P_VALID_TO',            'DATE',     NULL, NULL,          p_valid_to);
    insert_value('P_DOCUMENT_NUMBER',     'VARCHAR2', p_document_number,   NULL, NULL);
    insert_value('P_ISSUED_BY',           'VARCHAR2', p_issued_by,         NULL, NULL);
    insert_value('P_ISSUED_DATE',         'DATE',     NULL, NULL,          p_issued_date);
    insert_value('P_ISSUED_AT',           'VARCHAR2', p_issued_at,         NULL, NULL);
    insert_value('P_ISSUING_AUTHORITY',   'VARCHAR2', p_issuing_authority, NULL, NULL);
    insert_value('P_DOCUMENT_ID',   'VARCHAR2', p_document_id, NULL, NULL);
    insert_value('P_DOCUMENT_RECORD_ID',   'VARCHAR2', NULL, p_document_record_id, NULL);

    insert_value('P_WORKFLOW_TYPE',   'VARCHAR2', 'Add Document', NULL, NULL);
    insert_value('P_LOGIN_PERSON_ID', 'NUMBER',   NULL, l_person_id,   NULL);
    insert_value('P_ACTIVITY_ID',     'NUMBER',   NULL, l_activity_id, NULL);
    insert_value('P_REVIEW_ACTID',    'NUMBER',   NULL, l_activity_id, NULL);

    ------------------------------------------------------------
    -- 12. Create Workflow Process
    ------------------------------------------------------------
    WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');

    ------------------------------------------------------------
    -- 13. Workflow Attributes
    ------------------------------------------------------------
    set_attr('APPROVAL_CREATOR_DISPLAY_NAME',   l_display_name);
    set_attr('APPROVAL_CREATOR_USERNAME',       l_username);
    set_attr('APPROVAL_GENERIC_URL',
        'JSP:/OA_HTML/OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&NtfId=-&#NID-' ||
        '&retainAM=Y&OAFunc=HR_PERINFO_SS');
    set_attr('COMMON_ATTRIBUTE_FOR_MESSAGES',   'OA.jsp');
    set_attr('IMG_VIEW_ACTION',                 '/OA_HTML/');
    set_attr('OTA_SKIP_REVIEW_PAGE',            'NO');
    set_attr('USER_NAME',                       l_username);
    set_attr('CREATOR_PERSON_USERNAME',         l_username);
    set_attr('CURRENT_PERSON_USERNAME',         l_username);
    set_attr('CREATOR_PERSON_DISPLAY_NAME',     l_display_name);
    set_attr('CURRENT_PERSON_DISPLAY_NAME',     l_display_name);
    set_attr('FORWARD_FROM_USERNAME',           l_username);
    set_attr('FORWARD_FROM_DISPLAY_NAME',       l_display_name);
    set_attr('FORWARD_TO_USERNAME',             'PQH_ROLE:19013');
    set_attr('FORWARD_TO_DISPLAY_NAME',         'HRG Roles');
    set_attr('FORWARD_TO_USER',                 'to HRG Roles');
    set_attr('HR_AME_APP_ID_ATTR',              '800');
    set_attr('HR_AME_TRAN_TYPE_ATTR',           'SSHRMS');
    set_attr('HR_RUNTIME_APPROVAL_REQ_FLAG',    'YES_DYNAMIC');
    set_attr('HR_APPROVAL_PRC_VERSION',         'V5');
    set_attr('HR_APR_NAME_ATTR',                'PQH_ROLE:19013');
    set_attr('HR_APPR_LIST_CLEAR_ON_REJECT',    'Y');
    set_attr('HR_APPR_NTF_ON_REJ_REQD',         'N');
    set_attr('HR_BLOCK_ATTR',                   'Y');
    set_attr('ON_SUBMIT_NTF_MSG_ATTR',          'HR_EMBED_NTF_ONSUBMIT_FWD_MSG1');
    set_attr('ON_APPROVAL_NTF_MSG_ATTR',        'HR_NOTIFY_ONAPPR_FWD_MSG1');
    set_attr('FYI_NTF_DETAILS',                 'Y');
    set_attr('HR_REVIEW_TEMPLATE_RN_ATTR',      'HR_REVIEWRN_NTF');
    set_attr('PROCESS_NAME',                    'HR_PERSONAL_INFO_JSP_PRC');
    set_attr('PROCESS_DISPLAY_NAME',            'Personal Information - Document Information');
    set_attr('PROCESS_ORDER_STRING',
        '%183177%1%183172%2%183768%3%183776%4%183764%5%');
    set_attr_num('HR_FIRST_ACTIVITY_ID',        183177);
    set_attr('HR_TRANS_PROCESS_DISPLAY_NAME',
        'plsql:hr_workflow_ss.getProcessDisplayName/&#NID');
    set_attr('PRC_MULTIPLE_FOR_APPROVALS',      'IGNORE');
    set_attr('PERFORMER',                       'SYSADMIN');
    set_attr('ENROLL_IN_CLASS_APPROVAL_MODE',   'SELF_BOOKING');
    set_attr('HR_OAF_NAVIGATION_ATTR',          'Y');
    set_attr('HR_OAF_EDIT_URL_ATTR',            'PQH_SS_EFFDATE');
    set_attr('HR_OAF_RFC_URL_ATTR',
        'JSP:/OA_HTML/OA.jsp?page=/oracle/apps/pqh/selfservice' ||
        '/workflow/webui/ReturnForCorrPG&retainAM=Y&NtfId=-&#NID-');
    set_attr('HR_GENERIC_URL_REDIRECT',
        'OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&OAFunc=HR_PERINFO_SS');
    set_attr('HR_PERZ_FUNCTION_NAME_ATTR',      'HR_PERINFO_SS');
    set_attr('HR_QUICK_FUNCTION',               'No');
    set_attr('HR_VIEW_PENDING',                 'N');
    set_attr('HR_EDA_MODE',                     'N');
    set_attr('HR_PERZ_LOCALIZATION_CODE_ATTR',  'KW');
    set_attr('HR_PERZ_ORGANIZATION_ID_ATTR',    '21');
    set_attr('HR_SECTION_DISPLAY_NAME',         'Document Information');
    set_attr('HR_REVIEW_HEADER_STYLE',          'PER_HEADER');
    set_attr('HR_PERINFO_PROCESS_SECTION',      'CONTACTS');
    set_attr('HR_PERINFO_ACTION_TYPE',          'ADD_OR_UPDATE');
    set_attr('HR_SELECTED_PERSON_TYPE_ATTR',    'E');
    set_attr('TRANSACTION_PRIVILEGE',           'PRIVATE');
    set_attr('HR_RESTRICT_EDIT_ATTR',           'N');
    set_attr('HR_RESTRICT_RFC_ATTR',            'N');
    set_attr('HR_CUSTOM_RETURN_FOR_CORR',       'N');
    set_attr('HR_TERM_SUP_FLAG',                'N');
    set_attr('SAVE_ATTACHMENT',                 'Y');
    set_attr('SAVE_FOR_LATER',                  'N');
    set_attr('HR_SALARY_BASIS_CHANGE_TOKEN',    'Salary Basis Change');
    set_attr('HR_CCMGR_COST_CENTER_LIST',
        'plsqlclob:hr_ccmgr_ss.get_noaccess_list/&CURRENT_PERSON_ID');
    set_attr('HR_DEPT_EMAIL',                   'TEC2579KQ');
    set_attr('TRAN_SUBMIT',                     'Y');
    set_attr('P_CALLED_FROM',                   'HR_PERINFO_SS');
    set_attr('P_EFFECTIVE_DATE',                TO_CHAR(SYSDATE, 'YYYY-MM-DD'));
    set_attr('P_ASSIGNMENT_ID',                 TO_CHAR(l_assignment_id));
    set_attr('HR_NTF_ATTACHMENTS_ATTR',
        'FND:entity=PQH_SS_ATTACHMENT&pk1name=TransactionId&pk1value='
        || TO_CHAR(l_transaction_id));
    set_attr('HR_ADDITIONAL_JSP_PARAMS_ATTR',
        '&pPersonId=' || TO_CHAR(l_person_id) ||
        '&pProcessName=HR_PERSONAL_INFO_JSP_PRC' ||
        '&pItemType=HRSSA&pCalledFrom=HR_PERINFO_SS&pEffectiveDate=');

    set_attr_num('TRANSACTION_ID',        l_transaction_id);
    set_attr_num('CURRENT_PERSON_ID',     l_person_id);
    set_attr_num('CURRENT_ASSIGNMENT_ID', l_assignment_id);

    set_attr('HR_APR_ORIG_SYSTEM_ATTR',   'PQH_ROLE');
    set_attr('HR_APR_ITEM_CLASS_ATTR',    'header');
    set_attr_num('HR_APR_ITEM_ID_ATTR',   l_transaction_id);
    set_attr('HR_APR_AUTHORITY_ATTR',     'Y');
    set_attr('HR_APR_CATEGORY_ATTR',      'A');
    set_attr('HR_APR_DISPLAY_NAME_ATTR',  'HRG Roles');
    set_attr('HR_APR_SOURCE_ATTR',        '11032');
    set_attr('HR_APR_API_INSERTION_ATTR', 'N');

    set_attr('FORWARD_TO_ORIG_SYS_ATTR',    'PQH_ROLE');
    set_attr('FORWARD_TO_ITEM_CLASS_ATTR',  'header');
    set_attr_num('FORWARD_TO_ITEM_ID_ATTR', l_transaction_id);
    set_attr('FORWARD_FROM_ORIG_SYS_ATTR',  'PER');

    set_attr('HR_NEW_TRANSACTION', 'TIMEOUT ^ APPROVETWICE ^ HR_TRANS_MONITOR');
    set_attr('HR_PARALLEL_ATTR',         'SERIAL');
    set_attr_num('HR_AME_APP_ID_ATTR',   800);

    BEGIN
        WF_ENGINE.SETITEMATTRTEXT('HRSSA', l_item_key, '.MAIL_QUERY', NULL);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    COMMIT;

    ------------------------------------------------------------
    -- 14. Start Workflow
    ------------------------------------------------------------
    WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);

    ------------------------------------------------------------
    -- 15. Notifications
    ------------------------------------------------------------
    MyDocumentNotif(
        p_item_key        => l_item_key,
        p_username        => l_username,
        p_display_name    => l_display_name,
        p_forward_to_role => l_forward_to_role,
        p_transaction_id  => l_transaction_id,
        x_first_notif_id  => l_notification_id
    );

    ------------------------------------------------------------
    -- 16. Return
    ------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT l_transaction_id  AS transaction_id,
               l_item_key        AS item_key,
               l_notification_id AS notification_id,
               'SUCCESS'         AS status,
               'Document request submitted successfully' AS message
        FROM DUAL;

    x_return_status := 'S';
    x_msg_data      := 'SUCCESS';

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        x_msg_data      := SQLERRM;
        x_return_status := 'E';
        OPEN p_recordset FOR
            SELECT NULL AS transaction_id, NULL AS item_key,
                   NULL AS notification_id, 'ERROR' AS status,
                   x_msg_data AS message FROM DUAL;
END UpdateDocumentRecord;



/* -------------------------------------------------------------------------
   PROCEDURE : DeleteDocumentRecord
   ------------------------------------------------------------------------- */

PROCEDURE DeleteDocumentRecord (
      p_emp_num            IN  VARCHAR2 DEFAULT NULL,
      p_email              IN  VARCHAR2 DEFAULT NULL,
      p_username           IN  VARCHAR2 DEFAULT NULL,
      x_return_status      OUT VARCHAR2,
      x_msg_data           OUT VARCHAR2,
      p_recordset          OUT SYS_REFCURSOR,
      p_document_record_id   IN  NUMBER      
  )
IS
    l_person_id         NUMBER;
    l_assignment_id     NUMBER;
    l_business_group_id NUMBER;
    l_org_id            NUMBER;
    l_transaction_id    NUMBER;
    l_item_key          VARCHAR2(200);
    l_step_id           NUMBER;
    l_activity_id       NUMBER := 183768;
    l_notification_id   NUMBER;
    l_username          VARCHAR2(100);
    l_user_id           NUMBER;
    l_resp_id           NUMBER;
    l_resp_appl_id      NUMBER;
    l_display_name      VARCHAR2(240);
    l_localization_code VARCHAR2(10);
    l_forward_to_role   VARCHAR2(320) := 'PQH_ROLE:19013';

    l_doc_type          VARCHAR2(240);
    l_cat_code          VARCHAR2(150);
    l_cat_name          VARCHAR2(240);
    l_sub_cat_code      VARCHAR2(150);
    l_sub_cat_name      VARCHAR2(240);
    l_doc_legislation   VARCHAR2(30);
    l_country           VARCHAR2(30);

    PROCEDURE insert_value (
        p_name     IN VARCHAR2,
        p_datatype IN VARCHAR2,
        p_varchar2 IN VARCHAR2 DEFAULT NULL,
        p_number   IN NUMBER   DEFAULT NULL,
        p_date     IN DATE     DEFAULT NULL
    ) IS
    BEGIN
        INSERT INTO hr_api_transaction_values (
            transaction_value_id, transaction_step_id, datatype, name,
            varchar2_value, number_value, date_value,
            original_varchar2_value, original_number_value, original_date_value,
            created_by, creation_date, last_update_date, last_updated_by, last_update_login
        )
        VALUES (
            hr_api_transaction_values_s.NEXTVAL, l_step_id, p_datatype, p_name,
            p_varchar2, p_number, p_date,
            p_varchar2, p_number, p_date,
            l_user_id, SYSDATE, SYSDATE, l_user_id, fnd_global.login_id
        );
    END insert_value;

    PROCEDURE set_attr (p_attr_name IN VARCHAR2, p_attr_value IN VARCHAR2) IS
    BEGIN
        WF_ENGINE.SETITEMATTRTEXT('HRSSA', l_item_key, p_attr_name, p_attr_value);
    EXCEPTION WHEN OTHERS THEN NULL;
    END set_attr;

    PROCEDURE set_attr_num (p_attr_name IN VARCHAR2, p_attr_value IN NUMBER) IS
    BEGIN
        WF_ENGINE.SETITEMATTRNUMBER('HRSSA', l_item_key, p_attr_name, p_attr_value);
    EXCEPTION WHEN OTHERS THEN NULL;
    END set_attr_num;

BEGIN
    x_return_status := 'E';
    x_msg_data      := NULL;

    ------------------------------------------------------------
    -- 0. Mandatory-field validation
    ------------------------------------------------------------
--    IF p_document_type_id IS NULL THEN
--        x_msg_data := 'Document Type Id is mandatory';
--        OPEN p_recordset FOR
--            SELECT NULL AS transaction_id, NULL AS item_key,
--                   NULL AS notification_id, 'ERROR' AS status,
--                   x_msg_data AS message FROM DUAL;
--        RETURN;
--    END IF;

--    IF p_document_number IS NULL THEN
--        x_msg_data := 'Document Number is mandatory';
--        OPEN p_recordset FOR
--            SELECT NULL AS transaction_id, NULL AS item_key,
--                   NULL AS notification_id, 'ERROR' AS status,
--                   x_msg_data AS message FROM DUAL;
--        RETURN;
--    END IF;

    ------------------------------------------------------------
    -- 0b. Resolve the document type from HR_DOCUMENT_TYPES_V
    ------------------------------------------------------------
--    BEGIN
--        SELECT document_type, category_code, category_name,
--               sub_category_code, sub_category_name, legislation_code
--        INTO   l_doc_type, l_cat_code, l_cat_name,
--               l_sub_cat_code, l_sub_cat_name, l_doc_legislation
--        FROM   hr_document_types_v
--        WHERE  document_type_id = p_document_type_id
--        AND    ROWNUM = 1;
--    EXCEPTION
--        WHEN NO_DATA_FOUND THEN
--            x_msg_data := 'Invalid Document Type Id: ' || p_document_type_id;
--            OPEN p_recordset FOR
--                SELECT NULL AS transaction_id, NULL AS item_key,
--                       NULL AS notification_id, 'ERROR' AS status,
--                       x_msg_data AS message FROM DUAL;
--            RETURN;
--    END;
--
--    l_country := NVL(p_country, NVL(l_doc_legislation, 'KW'));

    ------------------------------------------------------------
    -- 1. Resolve Username
    ------------------------------------------------------------
    BEGIN
        SELECT user_name
        INTO   l_username
        FROM (
            SELECT fu.user_name, 1 AS priority
            FROM   fnd_user fu
            WHERE  p_username IS NOT NULL AND fu.user_name = p_username
            UNION ALL
            SELECT fu.user_name, 2 AS priority
            FROM   fnd_user fu JOIN per_all_people_f papf ON fu.employee_id = papf.person_id
            WHERE  p_username IS NULL AND p_emp_num IS NOT NULL
            AND    papf.employee_number = p_emp_num
            AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
            UNION ALL
            SELECT fu.user_name, 3 AS priority
            FROM   fnd_user fu
            WHERE  p_username IS NULL AND p_emp_num IS NULL AND p_email IS NOT NULL
            AND    UPPER(fu.email_address) = UPPER(p_email)
        )
        ORDER BY priority
        FETCH FIRST 1 ROW ONLY;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN l_username := 'SYSADMIN';
    END;

    IF l_username IS NULL THEN l_username := 'SYSADMIN'; END IF;

    ------------------------------------------------------------
    -- 2. Employee Details
    ------------------------------------------------------------
    BEGIN
        SELECT papf.person_id, papf.business_group_id,
               paaf.assignment_id, paaf.organization_id
        INTO   l_person_id, l_business_group_id, l_assignment_id, l_org_id
        FROM   per_all_people_f papf, per_all_assignments_f paaf
        WHERE  papf.person_id = paaf.person_id
        AND    papf.employee_number = p_emp_num
        AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND    SYSDATE BETWEEN paaf.effective_start_date AND paaf.effective_end_date
        AND    paaf.primary_flag = 'Y' AND paaf.assignment_type = 'E';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'Employee not found for emp_num: ' || p_emp_num;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;

    ------------------------------------------------------------
    -- 3. Display Name
    ------------------------------------------------------------
    BEGIN
        SELECT full_name INTO l_display_name
        FROM   per_all_people_f
        WHERE  person_id = l_person_id
        AND    SYSDATE BETWEEN effective_start_date AND effective_end_date;
    EXCEPTION WHEN OTHERS THEN l_display_name := l_username;
    END;

    ------------------------------------------------------------
    -- 4. Localization Code
    ------------------------------------------------------------
    BEGIN
        SELECT NVL(legislation_code, 'US') INTO l_localization_code
        FROM   per_business_groups WHERE business_group_id = l_business_group_id;
    EXCEPTION WHEN OTHERS THEN l_localization_code := 'US';
    END;

    ------------------------------------------------------------
    -- 5. FND User ID
    ------------------------------------------------------------
    BEGIN
        SELECT user_id INTO l_user_id
        FROM   fnd_user WHERE user_name = l_username AND ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'FND User not found: ' || l_username;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;

    ------------------------------------------------------------
    -- 6. HRMS Responsibility
    ------------------------------------------------------------
    BEGIN
        SELECT fr.responsibility_id, fr.application_id
        INTO   l_resp_id, l_resp_appl_id
        FROM   fnd_user_resp_groups_direct furg, fnd_responsibility fr
        WHERE  furg.user_id = l_user_id
        AND    furg.responsibility_id = fr.responsibility_id
        AND    furg.responsibility_application_id = fr.application_id
        AND    fr.application_id = 800
        AND    SYSDATE BETWEEN NVL(furg.start_date, SYSDATE-1) AND NVL(furg.end_date, SYSDATE+1)
        AND    ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            BEGIN
                SELECT responsibility_id, application_id
                INTO   l_resp_id, l_resp_appl_id
                FROM   fnd_responsibility WHERE application_id = 800 AND ROWNUM = 1;
            EXCEPTION WHEN OTHERS THEN
                l_resp_id := 20003; l_resp_appl_id := 800;
            END;
    END;

    ------------------------------------------------------------
    -- 7. Init FND + Org Context
    ------------------------------------------------------------
    fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);
    BEGIN
        DBMS_APPLICATION_INFO.set_client_info(l_org_id);
        MO_GLOBAL.set_policy_context('S', l_org_id);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    ------------------------------------------------------------
    -- 8. Item Key
    ------------------------------------------------------------
    SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL INTO l_item_key FROM DUAL;

    ------------------------------------------------------------
    -- 9. Transaction header
    ------------------------------------------------------------
    SELECT hr_api_transactions_s.NEXTVAL INTO l_transaction_id FROM dual;

    INSERT INTO hr_api_transactions (
        transaction_id, item_key, TRANSACTION_PRIVILEGE, process_name, status,
        creator_person_id, creation_date, item_type, SECTION_DISPLAY_NAME,
        FUNCTION_ID, TRANSACTION_REF_TABLE, TRANSACTION_REF_ID, TRANSACTION_TYPE,
        ASSIGNMENT_ID, API_ADDTNL_INFO, SELECTED_PERSON_ID, TRANSACTION_EFFECTIVE_DATE
    )
    VALUES (
        l_transaction_id, l_item_key, 'PRIVATE', 'HR_PERSONAL_INFO_JSP_PRC', 'Y',
        l_person_id, SYSDATE, 'HRSSA', 'Document Information',
        1003065, 'HR_API_TRANSACTIONS', l_transaction_id, 'WF',
        l_assignment_id, 'DOC_CR_NEW', l_person_id, SYSDATE
    );

    ------------------------------------------------------------
    -- 10. Transaction Step
    ------------------------------------------------------------
    INSERT INTO hr_api_transaction_steps (
        transaction_step_id, transaction_id, api_name, processing_order,
        item_type, item_key, activity_id, creator_person_id, OBJECT_VERSION_NUMBER
    )
    VALUES (
        hr_api_transaction_steps_s.NEXTVAL, l_transaction_id,
        'HR_PROCESS_DOC_OF_RECORD_SS.PROCESS_DOR', 3,
        'HRSSA', l_item_key, l_activity_id, l_person_id, '1'
    )
    RETURNING transaction_step_id INTO l_step_id;

    ------------------------------------------------------------
    -- 11. Transaction Values
    ------------------------------------------------------------
    insert_value('P_ACTION', 'VARCHAR2', 'INSERT', NULL, NULL);

    insert_value('P_PERSON_ID',         'NUMBER',   NULL, l_person_id,         NULL);
    insert_value('P_BUSINESS_GROUP_ID', 'NUMBER',   NULL, l_business_group_id, NULL);
    insert_value('P_ASSIGNMENT_ID',     'NUMBER',   NULL, l_assignment_id,     NULL);
    insert_value('P_ITEM_KEY',          'VARCHAR2', l_item_key, NULL,          NULL);
    insert_value('P_ITEM_TYPE',         'VARCHAR2', 'HRSSA',    NULL,          NULL);

    insert_value('P_CONTACT_OPERATION',    'VARCHAR2', 'DOC_CR_NEW',      NULL, NULL);
    insert_value('P_PROCESS_SECTION_NAME', 'VARCHAR2', 'CREATE_DOCUMENT', NULL, NULL);
    insert_value('P_REVIEW_PROC_CALL',     'VARCHAR2', 'HrDocuments',     NULL, NULL);

  
    insert_value('P_DOCUMENT_RECORD_ID',   'VARCHAR2', NULL, p_document_record_id, NULL);

    insert_value('P_WORKFLOW_TYPE',   'VARCHAR2', 'Add Document', NULL, NULL);
    insert_value('P_LOGIN_PERSON_ID', 'NUMBER',   NULL, l_person_id,   NULL);
    insert_value('P_ACTIVITY_ID',     'NUMBER',   NULL, l_activity_id, NULL);
    insert_value('P_REVIEW_ACTID',    'NUMBER',   NULL, l_activity_id, NULL);

    ------------------------------------------------------------
    -- 12. Create Workflow Process
    ------------------------------------------------------------
    WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');

    ------------------------------------------------------------
    -- 13. Workflow Attributes
    ------------------------------------------------------------
    set_attr('APPROVAL_CREATOR_DISPLAY_NAME',   l_display_name);
    set_attr('APPROVAL_CREATOR_USERNAME',       l_username);
    set_attr('APPROVAL_GENERIC_URL',
        'JSP:/OA_HTML/OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&NtfId=-&#NID-' ||
        '&retainAM=Y&OAFunc=HR_PERINFO_SS');
    set_attr('COMMON_ATTRIBUTE_FOR_MESSAGES',   'OA.jsp');
    set_attr('IMG_VIEW_ACTION',                 '/OA_HTML/');
    set_attr('OTA_SKIP_REVIEW_PAGE',            'NO');
    set_attr('USER_NAME',                       l_username);
    set_attr('CREATOR_PERSON_USERNAME',         l_username);
    set_attr('CURRENT_PERSON_USERNAME',         l_username);
    set_attr('CREATOR_PERSON_DISPLAY_NAME',     l_display_name);
    set_attr('CURRENT_PERSON_DISPLAY_NAME',     l_display_name);
    set_attr('FORWARD_FROM_USERNAME',           l_username);
    set_attr('FORWARD_FROM_DISPLAY_NAME',       l_display_name);
    set_attr('FORWARD_TO_USERNAME',             'PQH_ROLE:19013');
    set_attr('FORWARD_TO_DISPLAY_NAME',         'HRG Roles');
    set_attr('FORWARD_TO_USER',                 'to HRG Roles');
    set_attr('HR_AME_APP_ID_ATTR',              '800');
    set_attr('HR_AME_TRAN_TYPE_ATTR',           'SSHRMS');
    set_attr('HR_RUNTIME_APPROVAL_REQ_FLAG',    'YES_DYNAMIC');
    set_attr('HR_APPROVAL_PRC_VERSION',         'V5');
    set_attr('HR_APR_NAME_ATTR',                'PQH_ROLE:19013');
    set_attr('HR_APPR_LIST_CLEAR_ON_REJECT',    'Y');
    set_attr('HR_APPR_NTF_ON_REJ_REQD',         'N');
    set_attr('HR_BLOCK_ATTR',                   'Y');
    set_attr('ON_SUBMIT_NTF_MSG_ATTR',          'HR_EMBED_NTF_ONSUBMIT_FWD_MSG1');
    set_attr('ON_APPROVAL_NTF_MSG_ATTR',        'HR_NOTIFY_ONAPPR_FWD_MSG1');
    set_attr('FYI_NTF_DETAILS',                 'Y');
    set_attr('HR_REVIEW_TEMPLATE_RN_ATTR',      'HR_REVIEWRN_NTF');
    set_attr('PROCESS_NAME',                    'HR_PERSONAL_INFO_JSP_PRC');
    set_attr('PROCESS_DISPLAY_NAME',            'Personal Information - Document Information');
    set_attr('PROCESS_ORDER_STRING',
        '%183177%1%183172%2%183768%3%183776%4%183764%5%');
    set_attr_num('HR_FIRST_ACTIVITY_ID',        183177);
    set_attr('HR_TRANS_PROCESS_DISPLAY_NAME',
        'plsql:hr_workflow_ss.getProcessDisplayName/&#NID');
    set_attr('PRC_MULTIPLE_FOR_APPROVALS',      'IGNORE');
    set_attr('PERFORMER',                       'SYSADMIN');
    set_attr('ENROLL_IN_CLASS_APPROVAL_MODE',   'SELF_BOOKING');
    set_attr('HR_OAF_NAVIGATION_ATTR',          'Y');
    set_attr('HR_OAF_EDIT_URL_ATTR',            'PQH_SS_EFFDATE');
    set_attr('HR_OAF_RFC_URL_ATTR',
        'JSP:/OA_HTML/OA.jsp?page=/oracle/apps/pqh/selfservice' ||
        '/workflow/webui/ReturnForCorrPG&retainAM=Y&NtfId=-&#NID-');
    set_attr('HR_GENERIC_URL_REDIRECT',
        'OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&OAFunc=HR_PERINFO_SS');
    set_attr('HR_PERZ_FUNCTION_NAME_ATTR',      'HR_PERINFO_SS');
    set_attr('HR_QUICK_FUNCTION',               'No');
    set_attr('HR_VIEW_PENDING',                 'N');
    set_attr('HR_EDA_MODE',                     'N');
    set_attr('HR_PERZ_LOCALIZATION_CODE_ATTR',  'KW');
    set_attr('HR_PERZ_ORGANIZATION_ID_ATTR',    '21');
    set_attr('HR_SECTION_DISPLAY_NAME',         'Document Information');
    set_attr('HR_REVIEW_HEADER_STYLE',          'PER_HEADER');
    set_attr('HR_PERINFO_PROCESS_SECTION',      'CONTACTS');
    set_attr('HR_PERINFO_ACTION_TYPE',          'ADD_OR_UPDATE');
    set_attr('HR_SELECTED_PERSON_TYPE_ATTR',    'E');
    set_attr('TRANSACTION_PRIVILEGE',           'PRIVATE');
    set_attr('HR_RESTRICT_EDIT_ATTR',           'N');
    set_attr('HR_RESTRICT_RFC_ATTR',            'N');
    set_attr('HR_CUSTOM_RETURN_FOR_CORR',       'N');
    set_attr('HR_TERM_SUP_FLAG',                'N');
    set_attr('SAVE_ATTACHMENT',                 'Y');
    set_attr('SAVE_FOR_LATER',                  'N');
    set_attr('HR_SALARY_BASIS_CHANGE_TOKEN',    'Salary Basis Change');
    set_attr('HR_CCMGR_COST_CENTER_LIST',
        'plsqlclob:hr_ccmgr_ss.get_noaccess_list/&CURRENT_PERSON_ID');
    set_attr('HR_DEPT_EMAIL',                   'TEC2579KQ');
    set_attr('TRAN_SUBMIT',                     'Y');
    set_attr('P_CALLED_FROM',                   'HR_PERINFO_SS');
    set_attr('P_EFFECTIVE_DATE',                TO_CHAR(SYSDATE, 'YYYY-MM-DD'));
    set_attr('P_ASSIGNMENT_ID',                 TO_CHAR(l_assignment_id));
    set_attr('HR_NTF_ATTACHMENTS_ATTR',
        'FND:entity=PQH_SS_ATTACHMENT&pk1name=TransactionId&pk1value='
        || TO_CHAR(l_transaction_id));
    set_attr('HR_ADDITIONAL_JSP_PARAMS_ATTR',
        '&pPersonId=' || TO_CHAR(l_person_id) ||
        '&pProcessName=HR_PERSONAL_INFO_JSP_PRC' ||
        '&pItemType=HRSSA&pCalledFrom=HR_PERINFO_SS&pEffectiveDate=');

    set_attr_num('TRANSACTION_ID',        l_transaction_id);
    set_attr_num('CURRENT_PERSON_ID',     l_person_id);
    set_attr_num('CURRENT_ASSIGNMENT_ID', l_assignment_id);

    set_attr('HR_APR_ORIG_SYSTEM_ATTR',   'PQH_ROLE');
    set_attr('HR_APR_ITEM_CLASS_ATTR',    'header');
    set_attr_num('HR_APR_ITEM_ID_ATTR',   l_transaction_id);
    set_attr('HR_APR_AUTHORITY_ATTR',     'Y');
    set_attr('HR_APR_CATEGORY_ATTR',      'A');
    set_attr('HR_APR_DISPLAY_NAME_ATTR',  'HRG Roles');
    set_attr('HR_APR_SOURCE_ATTR',        '11032');
    set_attr('HR_APR_API_INSERTION_ATTR', 'N');

    set_attr('FORWARD_TO_ORIG_SYS_ATTR',    'PQH_ROLE');
    set_attr('FORWARD_TO_ITEM_CLASS_ATTR',  'header');
    set_attr_num('FORWARD_TO_ITEM_ID_ATTR', l_transaction_id);
    set_attr('FORWARD_FROM_ORIG_SYS_ATTR',  'PER');

    set_attr('HR_NEW_TRANSACTION', 'TIMEOUT ^ APPROVETWICE ^ HR_TRANS_MONITOR');
    set_attr('HR_PARALLEL_ATTR',         'SERIAL');
    set_attr_num('HR_AME_APP_ID_ATTR',   800);

    BEGIN
        WF_ENGINE.SETITEMATTRTEXT('HRSSA', l_item_key, '.MAIL_QUERY', NULL);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    COMMIT;

    ------------------------------------------------------------
    -- 14. Start Workflow
    ------------------------------------------------------------
    WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);

    ------------------------------------------------------------
    -- 15. Notifications
    ------------------------------------------------------------
    MyDocumentNotif(
        p_item_key        => l_item_key,
        p_username        => l_username,
        p_display_name    => l_display_name,
        p_forward_to_role => l_forward_to_role,
        p_transaction_id  => l_transaction_id,
        x_first_notif_id  => l_notification_id
    );

    ------------------------------------------------------------
    -- 16. Return
    ------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT l_transaction_id  AS transaction_id,
               l_item_key        AS item_key,
               l_notification_id AS notification_id,
               'SUCCESS'         AS status,
               'Document request submitted successfully' AS message
        FROM DUAL;

    x_return_status := 'S';
    x_msg_data      := 'SUCCESS';

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        x_msg_data      := SQLERRM;
        x_return_status := 'E';
        OPEN p_recordset FOR
            SELECT NULL AS transaction_id, NULL AS item_key,
                   NULL AS notification_id, 'ERROR' AS status,
                   x_msg_data AS message FROM DUAL;
END DeleteDocumentRecord;



PROCEDURE EventRegistrationNotif (
    p_item_key           IN  VARCHAR2,
    p_username           IN  VARCHAR2,
    p_display_name       IN  VARCHAR2,
    p_forward_to_role    IN  VARCHAR2,
    p_transaction_id     IN  NUMBER,
    x_first_notif_id     OUT NUMBER
)
IS
    l_nid                   NUMBER;
    l_act_id_fwd            NUMBER := 176980;
    l_act_id_appr           NUMBER := 176954;
    l_context_fwd           VARCHAR2(200);
    l_context_appr          VARCHAR2(200);
    l_group_nid             NUMBER;
    l_first_approver_nid    NUMBER;
    l_notification_id       NUMBER;
    l_username              VARCHAR2(100);
    l_forward_to_role_local VARCHAR2(320);
BEGIN
    l_username              := p_username;
    l_forward_to_role_local := p_forward_to_role;
 
    l_context_fwd  := 'HRSSA:' || p_item_key || ':' || l_act_id_fwd;
    l_context_appr := 'HRSSA:' || p_item_key || ':' || l_act_id_appr;
 
    --------------------------------------------------------
    -- 1. Submitter FYI Notification
    --------------------------------------------------------
    l_nid := WF_NOTIFICATION.SEND(
                 role     => p_username,
                 msg_type => 'HRSSA',
                 msg_name => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
             );
 
    BEGIN
        WF_NOTIFICATION.SETATTRTEXT(l_nid, 'PROCESS_DISPLAY_NAME',
            'Personal Information - Event Registration');
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
 
    BEGIN
        WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FORWARD_TO_DISPLAY_NAME', 'HRG Roles');
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
 
    BEGIN
        WF_NOTIFICATION.SETATTRNUMBER(l_nid, 'TRANSACTION_ID', p_transaction_id);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
 
    UPDATE wf_notifications
    SET    callback           = 'WF_ENGINE.CB',
           context            = l_context_fwd,
           original_recipient = p_username,
           from_user          = 'SYSADMIN',
           to_user            = p_display_name,
           from_role          = 'SYSADMIN',
           item_key           = p_item_key,
           due_date           = SYSDATE + 365,
           end_date           = NULL,
           status             = 'OPEN'
    WHERE  notification_id = l_nid;
 
    l_notification_id := l_nid;
    x_first_notif_id  := l_nid;
 
    --------------------------------------------------------
    -- 2. Approver Notifications (single level - PQH_ROLE:19013)
    --------------------------------------------------------
    l_first_approver_nid := NULL;
    l_group_nid          := NULL;
 
    FOR r IN (
        SELECT wu.name, wu.display_name
        FROM   wf_user_roles ur,
               wf_users wu
        WHERE  ur.role_name = p_forward_to_role
        AND    ur.partition_id NOT IN (9,8,7,6,4)
        AND    wu.name = ur.user_name
        AND    wu.status = 'ACTIVE'
        ORDER BY wu.display_name
    )
    LOOP
        l_nid := WF_NOTIFICATION.SEND(
                     role     => r.name,
                     msg_type => 'HRSSA',
                     msg_name => 'HR_EMBED_RN_NTF_APPR_MSG'
                 );
 
        IF l_first_approver_nid IS NULL THEN
            l_first_approver_nid := l_nid;
            l_group_nid          := l_nid;
        END IF;
 
        BEGIN
            WF_NOTIFICATION.SETATTRTEXT(l_nid, 'CREATOR_PERSON_DISPLAY_NAME', p_display_name);
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
 
        BEGIN
            WF_NOTIFICATION.SETATTRNUMBER(l_nid, 'TRANSACTION_ID', p_transaction_id);
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
 
        BEGIN
            WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FORWARD_TO_USERNAME', p_forward_to_role);
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
 
        BEGIN
            WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FROM_ROLE', p_username);
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
 
        UPDATE wf_notifications
        SET    group_id           = l_group_nid,
               callback           = 'WF_ENGINE.CB',
               context            = l_context_appr,
               original_recipient = r.name,
               from_user          = p_display_name,
               to_user            = r.display_name,
               from_role          = p_username,
               item_key           = p_item_key,
               due_date           = SYSDATE + 365,
               end_date           = NULL,
               status             = 'OPEN'
        WHERE  notification_id = l_nid;
 
    END LOOP;
 
    --------------------------------------------------------
    -- 3. Activity Status population
    --------------------------------------------------------
    BEGIN
        DELETE FROM wf_item_activity_statuses WHERE item_key = p_item_key;
 
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 43533,  'ACTIVE',    NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 56);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176916, 'COMPLETE',  'EQ',                 NULL,                    NULL,              SYSDATE, SYSDATE, 23);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176954, 'NOTIFIED',  NULL,                 l_forward_to_role_local, l_group_nid,       SYSDATE, SYSDATE, 29);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176968, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 27);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176971, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 21);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176980, 'COMPLETE',  NULL,                 l_username,              l_notification_id, SYSDATE, SYSDATE, 25);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180783, 'ACTIVE',    NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 20);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180787, 'COMPLETE',  'APPROVAL',           NULL,                    NULL,              SYSDATE, SYSDATE, 18);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180791, 'COMPLETE',  'N',                  NULL,                    NULL,              SYSDATE, SYSDATE, 16);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180796, 'COMPLETE',  'Y',                  NULL,                    NULL,              SYSDATE, SYSDATE, 14);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180798, 'COMPLETE',  'F',                  NULL,                    NULL,              SYSDATE, SYSDATE, 12);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180800, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 10);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183170, 'COMPLETE',  'RESUBMIT',           NULL,                    NULL,              SYSDATE, SYSDATE, 59);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183172, 'COMPLETE',  'HR_NEXT',            NULL,                    NULL,              SYSDATE, SYSDATE, 66);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183176, 'ACTIVE',    NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE,  9);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183177, 'COMPLETE',  'HR_ADD_CONTACTS',    NULL,                    NULL,              SYSDATE, SYSDATE, 63);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183180, 'ACTIVE',    NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 69);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183184, 'COMPLETE',  'SUCCESS',            NULL,                    NULL,              SYSDATE, SYSDATE, 61);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183188, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 57);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183740, 'NOTIFIED',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 32);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183748, 'COMPLETE',  'Y',                  NULL,                    NULL,              SYSDATE, SYSDATE,  2);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183756, 'COMPLETE',  'NEXT',               NULL,                    NULL,              SYSDATE, SYSDATE,  7);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183764, 'COMPLETE',  'NEXT',               NULL,                    NULL,              SYSDATE, SYSDATE,  4);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183768, 'COMPLETE',  'HR_NEXT',            NULL,                    NULL,              SYSDATE, SYSDATE, 74);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183776, 'COMPLETE',  'NEXT',               NULL,                    NULL,              SYSDATE, SYSDATE, 77);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183778, 'COMPLETE',  'HR_ADD_UPD_CONTACT', NULL,                    NULL,              SYSDATE, SYSDATE, 72);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183788, 'COMPLETE',  NULL,                 NULL,                    NULL,              SYSDATE, SYSDATE, 70);
 
        COMMIT;
    END;
 
    COMMIT;
 
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END EventRegistrationNotif;
 
 
/* =========================================================================
   PART 3 - EventRegistration BODY (paste AFTER EventRegistrationNotif)
   ========================================================================= */
 
PROCEDURE EventRegistration (
    p_emp_num            IN  VARCHAR2 DEFAULT NULL,
    p_email              IN  VARCHAR2 DEFAULT NULL,
    p_username           IN  VARCHAR2 DEFAULT NULL,
    x_return_status      OUT VARCHAR2,
    x_msg_data           OUT VARCHAR2,
    p_recordset          OUT SYS_REFCURSOR,
    p_event_title        IN  VARCHAR2,
    p_event_start_date   IN  DATE,
    p_event_end_date     IN  DATE,
    p_location           IN  VARCHAR2 DEFAULT NULL,
    p_country_region     IN  VARCHAR2 DEFAULT NULL,
    p_country            IN  VARCHAR2 DEFAULT NULL,
    p_visa_status        IN  VARCHAR2 DEFAULT NULL,
    p_passport_valid_6m  IN  VARCHAR2 DEFAULT NULL,
    p_organizer_sponsor  IN  VARCHAR2 DEFAULT NULL,
    p_event_type         IN  VARCHAR2 DEFAULT NULL,
    p_dev_plan_flag      IN  VARCHAR2 DEFAULT NULL,
    p_justification      IN  VARCHAR2 DEFAULT NULL,
    p_msg                IN  VARCHAR2 DEFAULT NULL
)
IS
    l_person_id         NUMBER;
    l_assignment_id     NUMBER;
    l_business_group_id NUMBER;
    l_org_id            NUMBER;
    l_transaction_id    NUMBER;
    l_item_key          VARCHAR2(200);
    l_step_id           NUMBER;
    l_activity_id       NUMBER := 183768;
    l_notification_id   NUMBER;
    l_username          VARCHAR2(100);
    l_user_id           NUMBER;
    l_resp_id           NUMBER;
    l_resp_appl_id      NUMBER;
    l_display_name      VARCHAR2(240);
    l_localization_code VARCHAR2(10);
    l_forward_to_role   VARCHAR2(320) := 'PQH_ROLE:19013';   -- single level
    l_event_days        NUMBER;
 
    PROCEDURE insert_value (
        p_name     IN VARCHAR2,
        p_datatype IN VARCHAR2,
        p_varchar2 IN VARCHAR2 DEFAULT NULL,
        p_number   IN NUMBER   DEFAULT NULL,
        p_date     IN DATE     DEFAULT NULL
    ) IS
    BEGIN
        INSERT INTO hr_api_transaction_values (
            transaction_value_id, transaction_step_id, datatype, name,
            varchar2_value, number_value, date_value,
            original_varchar2_value, original_number_value, original_date_value,
            created_by, creation_date, last_update_date, last_updated_by, last_update_login
        )
        VALUES (
            hr_api_transaction_values_s.NEXTVAL, l_step_id, p_datatype, p_name,
            p_varchar2, p_number, p_date,
            p_varchar2, p_number, p_date,
            l_user_id, SYSDATE, SYSDATE, l_user_id, fnd_global.login_id
        );
    END insert_value;
 
    PROCEDURE set_attr (p_attr_name IN VARCHAR2, p_attr_value IN VARCHAR2) IS
    BEGIN
        WF_ENGINE.SETITEMATTRTEXT('HRSSA', l_item_key, p_attr_name, p_attr_value);
    EXCEPTION WHEN OTHERS THEN NULL;
    END set_attr;
 
    PROCEDURE set_attr_num (p_attr_name IN VARCHAR2, p_attr_value IN NUMBER) IS
    BEGIN
        WF_ENGINE.SETITEMATTRNUMBER('HRSSA', l_item_key, p_attr_name, p_attr_value);
    EXCEPTION WHEN OTHERS THEN NULL;
    END set_attr_num;
 
BEGIN
    x_return_status := 'E';
    x_msg_data      := NULL;
 
    ------------------------------------------------------------
    -- 0. Mandatory-field validation
    ------------------------------------------------------------
    IF p_event_title IS NULL THEN
        x_msg_data := 'Event Title is mandatory';
        OPEN p_recordset FOR
            SELECT NULL AS transaction_id, NULL AS item_key,
                   NULL AS notification_id, 'ERROR' AS status,
                   x_msg_data AS message FROM DUAL;
        RETURN;
    END IF;
 
    IF p_event_start_date IS NULL OR p_event_end_date IS NULL THEN
        x_msg_data := 'Event Start Date and End Date are mandatory';
        OPEN p_recordset FOR
            SELECT NULL AS transaction_id, NULL AS item_key,
                   NULL AS notification_id, 'ERROR' AS status,
                   x_msg_data AS message FROM DUAL;
        RETURN;
    END IF;
 
    -- Event Days = end - start + 1 (inclusive)
    l_event_days := (TRUNC(p_event_end_date) - TRUNC(p_event_start_date)) + 1;
    IF l_event_days < 1 THEN l_event_days := 1; END IF;
 
    ------------------------------------------------------------
    -- 1. Resolve Username
    ------------------------------------------------------------
    BEGIN
        SELECT user_name
        INTO   l_username
        FROM (
            SELECT fu.user_name, 1 AS priority
            FROM   fnd_user fu
            WHERE  p_username IS NOT NULL AND fu.user_name = p_username
            UNION ALL
            SELECT fu.user_name, 2 AS priority
            FROM   fnd_user fu JOIN per_all_people_f papf ON fu.employee_id = papf.person_id
            WHERE  p_username IS NULL AND p_emp_num IS NOT NULL
            AND    papf.employee_number = p_emp_num
            AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
            UNION ALL
            SELECT fu.user_name, 3 AS priority
            FROM   fnd_user fu
            WHERE  p_username IS NULL AND p_emp_num IS NULL AND p_email IS NOT NULL
            AND    UPPER(fu.email_address) = UPPER(p_email)
        )
        ORDER BY priority
        FETCH FIRST 1 ROW ONLY;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN l_username := 'SYSADMIN';
    END;
 
    IF l_username IS NULL THEN l_username := 'SYSADMIN'; END IF;
 
    ------------------------------------------------------------
    -- 2. Employee Details
    ------------------------------------------------------------
    BEGIN
        SELECT papf.person_id, papf.business_group_id,
               paaf.assignment_id, paaf.organization_id
        INTO   l_person_id, l_business_group_id, l_assignment_id, l_org_id
        FROM   per_all_people_f papf, per_all_assignments_f paaf
        WHERE  papf.person_id = paaf.person_id
        AND    papf.employee_number = p_emp_num
        AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND    SYSDATE BETWEEN paaf.effective_start_date AND paaf.effective_end_date
        AND    paaf.primary_flag = 'Y' AND paaf.assignment_type = 'E';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'Employee not found for emp_num: ' || p_emp_num;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;
 
    ------------------------------------------------------------
    -- 3. Display Name
    ------------------------------------------------------------
    BEGIN
        SELECT full_name INTO l_display_name
        FROM   per_all_people_f
        WHERE  person_id = l_person_id
        AND    SYSDATE BETWEEN effective_start_date AND effective_end_date;
    EXCEPTION WHEN OTHERS THEN l_display_name := l_username;
    END;
 
    ------------------------------------------------------------
    -- 4. Localization Code
    ------------------------------------------------------------
    BEGIN
        SELECT NVL(legislation_code, 'US') INTO l_localization_code
        FROM   per_business_groups WHERE business_group_id = l_business_group_id;
    EXCEPTION WHEN OTHERS THEN l_localization_code := 'US';
    END;
 
    ------------------------------------------------------------
    -- 5. FND User ID
    ------------------------------------------------------------
    BEGIN
        SELECT user_id INTO l_user_id
        FROM   fnd_user WHERE user_name = l_username AND ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'FND User not found: ' || l_username;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;
 
    ------------------------------------------------------------
    -- 6. HRMS Responsibility
    ------------------------------------------------------------
    BEGIN
        SELECT fr.responsibility_id, fr.application_id
        INTO   l_resp_id, l_resp_appl_id
        FROM   fnd_user_resp_groups_direct furg, fnd_responsibility fr
        WHERE  furg.user_id = l_user_id
        AND    furg.responsibility_id = fr.responsibility_id
        AND    furg.responsibility_application_id = fr.application_id
        AND    fr.application_id = 800
        AND    SYSDATE BETWEEN NVL(furg.start_date, SYSDATE-1) AND NVL(furg.end_date, SYSDATE+1)
        AND    ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            BEGIN
                SELECT responsibility_id, application_id
                INTO   l_resp_id, l_resp_appl_id
                FROM   fnd_responsibility WHERE application_id = 800 AND ROWNUM = 1;
            EXCEPTION WHEN OTHERS THEN
                l_resp_id := 20003; l_resp_appl_id := 800;
            END;
    END;
 
    ------------------------------------------------------------
    -- 7. Init FND + Org Context
    ------------------------------------------------------------
    fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);
    BEGIN
        DBMS_APPLICATION_INFO.set_client_info(l_org_id);
        MO_GLOBAL.set_policy_context('S', l_org_id);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
 
    ------------------------------------------------------------
    -- 8. Item Key
    ------------------------------------------------------------
    SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL INTO l_item_key FROM DUAL;
 
    ------------------------------------------------------------
    -- 9. Transaction header
    ------------------------------------------------------------
    SELECT hr_api_transactions_s.NEXTVAL INTO l_transaction_id FROM dual;
 
    INSERT INTO hr_api_transactions (
        transaction_id, item_key, TRANSACTION_PRIVILEGE, process_name, status,
        creator_person_id, creation_date, item_type, SECTION_DISPLAY_NAME,
        FUNCTION_ID, TRANSACTION_REF_TABLE, TRANSACTION_REF_ID, TRANSACTION_TYPE,
        ASSIGNMENT_ID, API_ADDTNL_INFO, SELECTED_PERSON_ID, TRANSACTION_EFFECTIVE_DATE
    )
    VALUES (
        l_transaction_id, l_item_key, 'PRIVATE', 'HR_PERSONAL_INFO_JSP_PRC', 'Y',
        l_person_id, SYSDATE, 'HRSSA', 'Event Registration',
        1003065, 'HR_API_TRANSACTIONS', l_transaction_id, 'WF',
        l_assignment_id, 'EVENT_REG_NEW', l_person_id, SYSDATE
    );
 
    ------------------------------------------------------------
    -- 10. Transaction Step
    ------------------------------------------------------------
    INSERT INTO hr_api_transaction_steps (
        transaction_step_id, transaction_id, api_name, processing_order,
        item_type, item_key, activity_id, creator_person_id, OBJECT_VERSION_NUMBER
    )
    VALUES (
        hr_api_transaction_steps_s.NEXTVAL, l_transaction_id,
        'HR_PROCESS_EVENT_REG_SS.PROCESS_API', 3,
        'HRSSA', l_item_key, l_activity_id, l_person_id, '1'
    )
    RETURNING transaction_step_id INTO l_step_id;
 
    ------------------------------------------------------------
    -- 11. Transaction Values (event form fields)
    ------------------------------------------------------------
    insert_value('P_ACTION', 'VARCHAR2', 'INSERT', NULL, NULL);
 
    insert_value('P_PERSON_ID',         'NUMBER',   NULL, l_person_id,         NULL);
    insert_value('P_BUSINESS_GROUP_ID', 'NUMBER',   NULL, l_business_group_id, NULL);
    insert_value('P_ASSIGNMENT_ID',     'NUMBER',   NULL, l_assignment_id,     NULL);
    insert_value('P_ITEM_KEY',          'VARCHAR2', l_item_key, NULL,          NULL);
    insert_value('P_ITEM_TYPE',         'VARCHAR2', 'HRSSA',    NULL,          NULL);
 
    insert_value('P_CONTACT_OPERATION',    'VARCHAR2', 'EVENT_REG_NEW',   NULL, NULL);
    insert_value('P_PROCESS_SECTION_NAME', 'VARCHAR2', 'CREATE_EVENT',    NULL, NULL);
    insert_value('P_REVIEW_PROC_CALL',     'VARCHAR2', 'HrEventReg',      NULL, NULL);
 
    -- ===== Event Registration fields =====
    insert_value('P_EVENT_TITLE',         'VARCHAR2', p_event_title,        NULL, NULL);
    insert_value('P_EVENT_START_DATE',    'DATE',     NULL, NULL,           p_event_start_date);
    insert_value('P_EVENT_END_DATE',      'DATE',     NULL, NULL,           p_event_end_date);
    insert_value('P_EVENT_DAYS',          'NUMBER',   NULL, l_event_days,    NULL);
    insert_value('P_LOCATION',            'VARCHAR2', p_location,           NULL, NULL);
    insert_value('P_COUNTRY_REGION',      'VARCHAR2', p_country_region,     NULL, NULL);
    insert_value('P_COUNTRY',             'VARCHAR2', p_country,            NULL, NULL);
    insert_value('P_VISA_STATUS',         'VARCHAR2', p_visa_status,        NULL, NULL);
    insert_value('P_PASSPORT_VALID_6M',   'VARCHAR2', p_passport_valid_6m,  NULL, NULL);
    insert_value('P_ORGANIZER_SPONSOR',   'VARCHAR2', p_organizer_sponsor,  NULL, NULL);
    insert_value('P_EVENT_TYPE',          'VARCHAR2', p_event_type,         NULL, NULL);
    insert_value('P_DEV_PLAN_FLAG',       'VARCHAR2', p_dev_plan_flag,      NULL, NULL);
    insert_value('P_JUSTIFICATION',       'VARCHAR2', p_justification,      NULL, NULL);
    insert_value('P_DECLARATION_MSG',     'VARCHAR2', p_msg,                NULL, NULL);
 
    insert_value('P_WORKFLOW_TYPE',   'VARCHAR2', 'Event Registration', NULL, NULL);
    insert_value('P_LOGIN_PERSON_ID', 'NUMBER',   NULL, l_person_id,   NULL);
    insert_value('P_ACTIVITY_ID',     'NUMBER',   NULL, l_activity_id, NULL);
    insert_value('P_REVIEW_ACTID',    'NUMBER',   NULL, l_activity_id, NULL);
 
    ------------------------------------------------------------
    -- 12. Create Workflow Process
    ------------------------------------------------------------
    WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');
 
    ------------------------------------------------------------
    -- 13. Workflow Attributes
    ------------------------------------------------------------
    set_attr('APPROVAL_CREATOR_DISPLAY_NAME',   l_display_name);
    set_attr('APPROVAL_CREATOR_USERNAME',       l_username);
    set_attr('APPROVAL_GENERIC_URL',
        'JSP:/OA_HTML/OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&NtfId=-&#NID-' ||
        '&retainAM=Y&OAFunc=HR_PERINFO_SS');
    set_attr('COMMON_ATTRIBUTE_FOR_MESSAGES',   'OA.jsp');
    set_attr('IMG_VIEW_ACTION',                 '/OA_HTML/');
    set_attr('OTA_SKIP_REVIEW_PAGE',            'NO');
    set_attr('USER_NAME',                       l_username);
    set_attr('CREATOR_PERSON_USERNAME',         l_username);
    set_attr('CURRENT_PERSON_USERNAME',         l_username);
    set_attr('CREATOR_PERSON_DISPLAY_NAME',     l_display_name);
    set_attr('CURRENT_PERSON_DISPLAY_NAME',     l_display_name);
    set_attr('FORWARD_FROM_USERNAME',           l_username);
    set_attr('FORWARD_FROM_DISPLAY_NAME',       l_display_name);
    set_attr('FORWARD_TO_USERNAME',             'PQH_ROLE:19013');
    set_attr('FORWARD_TO_DISPLAY_NAME',         'HRG Roles');
    set_attr('FORWARD_TO_USER',                 'to HRG Roles');
    set_attr('HR_AME_APP_ID_ATTR',              '800');
    set_attr('HR_AME_TRAN_TYPE_ATTR',           'SSHRMS');
    set_attr('HR_RUNTIME_APPROVAL_REQ_FLAG',    'YES_DYNAMIC');
    set_attr('HR_APPROVAL_PRC_VERSION',         'V5');
    set_attr('HR_APR_NAME_ATTR',                'PQH_ROLE:19013');
    set_attr('HR_APPR_LIST_CLEAR_ON_REJECT',    'Y');
    set_attr('HR_APPR_NTF_ON_REJ_REQD',         'N');
    set_attr('HR_BLOCK_ATTR',                   'Y');
    set_attr('ON_SUBMIT_NTF_MSG_ATTR',          'HR_EMBED_NTF_ONSUBMIT_FWD_MSG1');
    set_attr('ON_APPROVAL_NTF_MSG_ATTR',        'HR_NOTIFY_ONAPPR_FWD_MSG1');
    set_attr('FYI_NTF_DETAILS',                 'Y');
    set_attr('HR_REVIEW_TEMPLATE_RN_ATTR',      'HR_REVIEWRN_NTF');
    set_attr('PROCESS_NAME',                    'HR_PERSONAL_INFO_JSP_PRC');
    set_attr('PROCESS_DISPLAY_NAME',            'Personal Information - Event Registration');
    set_attr('PROCESS_ORDER_STRING',
        '%183177%1%183172%2%183768%3%183776%4%183764%5%');
    set_attr_num('HR_FIRST_ACTIVITY_ID',        183177);
    set_attr('HR_TRANS_PROCESS_DISPLAY_NAME',
        'plsql:hr_workflow_ss.getProcessDisplayName/&#NID');
    set_attr('PRC_MULTIPLE_FOR_APPROVALS',      'IGNORE');
    set_attr('PERFORMER',                       'SYSADMIN');
    set_attr('ENROLL_IN_CLASS_APPROVAL_MODE',   'SELF_BOOKING');
    set_attr('HR_OAF_NAVIGATION_ATTR',          'Y');
    set_attr('HR_OAF_EDIT_URL_ATTR',            'PQH_SS_EFFDATE');
    set_attr('HR_OAF_RFC_URL_ATTR',
        'JSP:/OA_HTML/OA.jsp?page=/oracle/apps/pqh/selfservice' ||
        '/workflow/webui/ReturnForCorrPG&retainAM=Y&NtfId=-&#NID-');
    set_attr('HR_GENERIC_URL_REDIRECT',
        'OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&OAFunc=HR_PERINFO_SS');
    set_attr('HR_PERZ_FUNCTION_NAME_ATTR',      'HR_PERINFO_SS');
    set_attr('HR_QUICK_FUNCTION',               'No');
    set_attr('HR_VIEW_PENDING',                 'N');
    set_attr('HR_EDA_MODE',                     'N');
    set_attr('HR_PERZ_LOCALIZATION_CODE_ATTR',  'KW');
    set_attr('HR_PERZ_ORGANIZATION_ID_ATTR',    '21');
    set_attr('HR_SECTION_DISPLAY_NAME',         'Event Registration');
    set_attr('HR_REVIEW_HEADER_STYLE',          'PER_HEADER');
    set_attr('HR_PERINFO_PROCESS_SECTION',      'CONTACTS');
    set_attr('HR_PERINFO_ACTION_TYPE',          'ADD_OR_UPDATE');
    set_attr('HR_SELECTED_PERSON_TYPE_ATTR',    'E');
    set_attr('TRANSACTION_PRIVILEGE',           'PRIVATE');
    set_attr('HR_RESTRICT_EDIT_ATTR',           'N');
    set_attr('HR_RESTRICT_RFC_ATTR',            'N');
    set_attr('HR_CUSTOM_RETURN_FOR_CORR',       'N');
    set_attr('HR_TERM_SUP_FLAG',                'N');
    set_attr('SAVE_ATTACHMENT',                 'Y');
    set_attr('SAVE_FOR_LATER',                  'N');
    set_attr('HR_SALARY_BASIS_CHANGE_TOKEN',    'Salary Basis Change');
    set_attr('HR_CCMGR_COST_CENTER_LIST',
        'plsqlclob:hr_ccmgr_ss.get_noaccess_list/&CURRENT_PERSON_ID');
    set_attr('HR_DEPT_EMAIL',                   'TEC2579KQ');
    set_attr('TRAN_SUBMIT',                     'Y');
    set_attr('P_CALLED_FROM',                   'HR_PERINFO_SS');
    set_attr('P_EFFECTIVE_DATE',                TO_CHAR(SYSDATE, 'YYYY-MM-DD'));
    set_attr('P_ASSIGNMENT_ID',                 TO_CHAR(l_assignment_id));
    set_attr('HR_NTF_ATTACHMENTS_ATTR',
        'FND:entity=PQH_SS_ATTACHMENT&pk1name=TransactionId&pk1value='
        || TO_CHAR(l_transaction_id));
    set_attr('HR_ADDITIONAL_JSP_PARAMS_ATTR',
        '&pPersonId=' || TO_CHAR(l_person_id) ||
        '&pProcessName=HR_PERSONAL_INFO_JSP_PRC' ||
        '&pItemType=HRSSA&pCalledFrom=HR_PERINFO_SS&pEffectiveDate=');
 
    set_attr_num('TRANSACTION_ID',        l_transaction_id);
    set_attr_num('CURRENT_PERSON_ID',     l_person_id);
    set_attr_num('CURRENT_ASSIGNMENT_ID', l_assignment_id);
 
    set_attr('HR_APR_ORIG_SYSTEM_ATTR',   'PQH_ROLE');
    set_attr('HR_APR_ITEM_CLASS_ATTR',    'header');
    set_attr_num('HR_APR_ITEM_ID_ATTR',   l_transaction_id);
    set_attr('HR_APR_AUTHORITY_ATTR',     'Y');
    set_attr('HR_APR_CATEGORY_ATTR',      'A');
    set_attr('HR_APR_DISPLAY_NAME_ATTR',  'HRG Roles');
    set_attr('HR_APR_SOURCE_ATTR',        '11032');
    set_attr('HR_APR_API_INSERTION_ATTR', 'N');
 
    set_attr('FORWARD_TO_ORIG_SYS_ATTR',    'PQH_ROLE');
    set_attr('FORWARD_TO_ITEM_CLASS_ATTR',  'header');
    set_attr_num('FORWARD_TO_ITEM_ID_ATTR', l_transaction_id);
    set_attr('FORWARD_FROM_ORIG_SYS_ATTR',  'PER');
 
    set_attr('HR_NEW_TRANSACTION', 'TIMEOUT ^ APPROVETWICE ^ HR_TRANS_MONITOR');
    set_attr('HR_PARALLEL_ATTR',         'SERIAL');
    set_attr_num('HR_AME_APP_ID_ATTR',   800);
 
    BEGIN
        WF_ENGINE.SETITEMATTRTEXT('HRSSA', l_item_key, '.MAIL_QUERY', NULL);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
 
    COMMIT;
 
    ------------------------------------------------------------
    -- 14. Start Workflow
    ------------------------------------------------------------
    WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);
 
    ------------------------------------------------------------
    -- 15. Notification (single level - PQH_ROLE:19013)
    ------------------------------------------------------------
    EventRegistrationNotif(
        p_item_key        => l_item_key,
        p_username        => l_username,
        p_display_name    => l_display_name,
        p_forward_to_role => l_forward_to_role,
        p_transaction_id  => l_transaction_id,
        x_first_notif_id  => l_notification_id
    );
 
    ------------------------------------------------------------
    -- 16. Return
    ------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT l_transaction_id  AS transaction_id,
               l_item_key        AS item_key,
               l_notification_id AS notification_id,
               'SUCCESS'         AS status,
               'Event registration request submitted successfully' AS message
        FROM DUAL;
 
    x_return_status := 'S';
    x_msg_data      := 'SUCCESS';
 
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        x_msg_data      := SQLERRM;
        x_return_status := 'E';
        OPEN p_recordset FOR
            SELECT NULL AS transaction_id, NULL AS item_key,
                   NULL AS notification_id, 'ERROR' AS status,
                   x_msg_data AS message FROM DUAL;
END EventRegistration;




/* =========================================================================
   PROCEDURE Name : ExtendLeaveUpdate
   Description    : Copy of ApplyLeave. Instead of INSERTing a new absence
                    record, it UPDATES the existing record identified by
                    p_request_id (absence_attendance_id) to extend the leave.
                    Author : Md Sohail Ali
   ========================================================================= */

PROCEDURE ExtendLeaveUpdate (
                        p_emp_num           IN VARCHAR2,
                        p_email             IN VARCHAR2,
                        p_username          IN VARCHAR2,
                        p_business_group_id IN NUMBER,
                        p_absence_type_id   IN NUMBER,
                        p_start_date        IN DATE,
                        p_end_date          IN DATE,
                        p_comments          IN VARCHAR2,
                        p_document_id       IN   NUMBER,
                        p_request_id        IN   NUMBER,       -- EXTEND CHANGE
                        x_return_status     OUT VARCHAR2,
                        x_msg_data          OUT VARCHAR2,
                        p_recordset      OUT SYS_REFCURSOR
                     ) AS

   ------------------------------------------------------------------------
   -- Local Variables
   ------------------------------------------------------------------------
   l_person_id            NUMBER;
   l_assignment_id        NUMBER;
   l_ovn                  NUMBER;
   l_full_name            VARCHAR2(240);

   -- Dates and Calcs
   l_trunc_start          DATE;
   l_trunc_end            DATE;
   l_absence_days         NUMBER;

   -- Direct Insert Variables
   l_new_id               NUMBER;
   l_occurrence           NUMBER;

   -- Manager Context
   l_approver_person_id   NUMBER;
   l_manager_role         VARCHAR2(100);
   l_manager_full_name    VARCHAR2(240);

   -- User Context
   l_fnd_user_id          NUMBER;
   l_fnd_user_name        VARCHAR2(100);
   l_resp_id              NUMBER;
   l_resp_appl_id         NUMBER;

   -- Transaction API Variables
   l_transaction_id       NUMBER;
   l_transaction_step_id  NUMBER;

   -- Workflow & Notification Variables
   l_wf_item_type         VARCHAR2(8)   := 'HRSSA';
   l_wf_process           VARCHAR2(30)  := 'HR_LOA_CREATE_JSP_PRC';
   l_wf_item_key          VARCHAR2(240);
   l_message_name         VARCHAR2(30)  := 'HR_NOTIFY_APPROVER_V4_MSG3';
   l_nid                  NUMBER;

   l_collision_count      NUMBER;

   -- New Variables for Transaction Attributes
   l_leave_type           VARCHAR2(240);
   l_req_title            VARCHAR2(30);
   l_req_first_name       VARCHAR2(150);
   l_req_last_name        VARCHAR2(150);

   -- Variables for ValidateLeave
   l_val_status           VARCHAR2(100);
   l_val_msg              VARCHAR2(4000);
   l_val_recordset        SYS_REFCURSOR;

BEGIN

   ------------------------------------------------------------------------
   -- Default SUCCESS
   ------------------------------------------------------------------------
   x_return_status := 'S';
   x_msg_data      := NULL;

   ------------------------------------------------------------------------
   -- 2. Fetch Employee details for transaction logic
   ------------------------------------------------------------------------
   IF (p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL) THEN
      x_msg_data := 'No identifier passed, using fallback logic';
   END IF;

   BEGIN
      SELECT person_id, object_version_number, full_name
      INTO l_person_id, l_ovn, l_full_name
      FROM (
            SELECT papf.person_id,
                   papf.object_version_number,
                   papf.full_name
            FROM per_all_people_f papf,
                 fnd_user fu
            WHERE papf.person_id = fu.employee_id(+)
            AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date
            AND (
                   papf.employee_number = p_emp_num
                OR UPPER(papf.email_address) = UPPER(p_email)
                OR fu.user_name = p_username
                )
           )
      WHERE ROWNUM = 1;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         x_msg_data := 'Employee not found - no action performed';
         DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"' || x_msg_data || '"');
         RETURN;
      WHEN OTHERS THEN
         x_msg_data := 'Employee fetch issue: ' || SQLERRM;
         DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"' || x_msg_data || '"');
         RETURN;
   END;

   ------------------------------------------------------------------------
   -- Check for Overlapping Leave (EXTEND CHANGE: exclude the record being extended)
   ------------------------------------------------------------------------
   IF l_person_id IS NOT NULL THEN
      SELECT COUNT(1)
      INTO l_collision_count
      FROM per_absence_attendances
      WHERE person_id = l_person_id
        AND absence_attendance_id <> p_request_id          -- EXTEND CHANGE
        AND TRUNC(p_start_date) <= date_end
        AND date_start           <= TRUNC(p_end_date);

      IF l_collision_count > 0 THEN
          x_return_status := 'E';
          x_msg_data := 'Error: Absence overlaps with an existing leave record for this period.';
          OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
          DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
          RETURN;
      END IF;
   END IF;

   ------------------------------------------------------------------------
   -- 2. Prepare Dates & Calculate Working Days
   ------------------------------------------------------------------------
   l_trunc_start := TRUNC(p_start_date);
   l_trunc_end   := TRUNC(p_end_date);

   IF l_trunc_start > l_trunc_end THEN
      x_msg_data := 'Start Date cannot be greater than End Date';
      DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"' || x_msg_data || '"');
      RETURN;
   END IF;

   DECLARE
      l_d DATE := l_trunc_start;
      l_c NUMBER := 0;
   BEGIN
      WHILE l_d <= l_trunc_end LOOP
         IF TRIM(TO_CHAR(l_d,'DY','NLS_DATE_LANGUAGE=AMERICAN')) NOT IN ('SAT','SUN') THEN
            l_c := l_c + 1;
         END IF;
         l_d := l_d + 1;
      END LOOP;
      l_absence_days := l_c;
   END;

   ------------------------------------------------------------------------
   -- 3. Fetch Manager Context
   ------------------------------------------------------------------------
   BEGIN
      SELECT a.supervisor_id, wr.name, p.full_name
      INTO l_approver_person_id, l_manager_role, l_manager_full_name
      FROM per_all_assignments_f a, per_all_people_f p, wf_roles wr
      WHERE a.person_id = l_person_id
      AND a.primary_flag = 'Y'
      AND a.supervisor_id = p.person_id
      AND p.person_id = wr.orig_system_id
      AND wr.orig_system = 'PER'
      AND l_trunc_start BETWEEN a.effective_start_date AND a.effective_end_date
      AND ROWNUM = 1;
   EXCEPTION
      WHEN OTHERS THEN
         l_approver_person_id := NULL;
         l_manager_role := NULL;
   END;

   ------------------------------------------------------------------------
   -- 4. User Context & Apps Initialize
   ------------------------------------------------------------------------
   BEGIN
      SELECT user_id, user_name INTO l_fnd_user_id, l_fnd_user_name
      FROM fnd_user WHERE employee_id = l_person_id AND ROWNUM = 1;
   EXCEPTION
      WHEN OTHERS THEN
         l_fnd_user_id := fnd_global.user_id;
         l_fnd_user_name := 'SYSTEM';
   END;

   BEGIN
      SELECT responsibility_id, application_id INTO l_resp_id, l_resp_appl_id
      FROM fnd_responsibility_vl
      WHERE responsibility_key = 'EMPLOYEE_DIRECT_ACCESS_V4.0' AND ROWNUM = 1;
   EXCEPTION
      WHEN OTHERS THEN
         l_resp_id := fnd_global.resp_id;
         l_resp_appl_id := fnd_global.resp_appl_id;
   END;

   fnd_global.apps_initialize(l_fnd_user_id, l_resp_id, l_resp_appl_id);

   ------------------------------------------------------------------------
   -- 5. UPDATE existing Leave Record   (EXTEND CHANGE: was INSERT)
   ------------------------------------------------------------------------
   l_new_id := p_request_id;   -- EXTEND CHANGE: reuse existing id for downstream linking

   UPDATE per_absence_attendances
   SET    date_start            = l_trunc_start,
          date_end              = l_trunc_end,
          absence_days          = l_absence_days,
          date_notification     = TRUNC(SYSDATE),
          comments              = p_comments,
          object_version_number = NVL(object_version_number,1) + 1,
          last_updated_by       = fnd_global.user_id,
          last_update_date      = SYSDATE,
          last_update_login     = fnd_global.login_id
   WHERE  absence_attendance_id = p_request_id;

   IF SQL%ROWCOUNT = 0 THEN
      x_return_status := 'E';
      x_msg_data := 'Leave request not found for request_id: ' || p_request_id;
      OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
      RETURN;
   END IF;

   ------------------------------------------------------------------------
   -- 6. Create Transaction (Populates hr_api_transactions)
   ------------------------------------------------------------------------
   SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL
    INTO   l_wf_item_key
  FROM   DUAL;

   hr_transaction_api.create_transaction(
        p_creator_person_id     => l_person_id,
        p_transaction_privilege => 'PRIVATE',
        p_product_code          => 'PER',
        p_status                => 'W',
        p_function_id           => 1003065,
        p_item_type             => l_wf_item_type,
        p_item_key              => l_wf_item_key,
        p_process_name          => l_wf_process,
        p_transaction_id        => l_transaction_id
   );

   -- Explicitly link the Transaction to the Leave Record we just updated
   BEGIN
      UPDATE hr_api_transactions
      SET transaction_ref_table = 'PER_ABSENCE_ATTENDANCES',
          transaction_ref_id = l_new_id
      WHERE transaction_id = l_transaction_id;
   EXCEPTION
      WHEN OTHERS THEN
         NULL;
   END;

   ------------------------------------------------------------------------
   -- 7. Create Transaction Step & Set Values
   ------------------------------------------------------------------------
   hr_transaction_api.create_transaction_step(
        p_creator_person_id      => l_person_id,
        p_transaction_id         => l_transaction_id,
        p_api_name               => 'HR_ABSENCE_ATTENDANCE_API.UPDATE_ABSENCE_ATTENDANCE',  -- EXTEND CHANGE
        p_item_type              => l_wf_item_type,
        p_item_key               => l_wf_item_key,
        p_transaction_step_id    => l_transaction_step_id,
        p_object_version_number  => l_ovn
   );

   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_PERSON_ID', l_person_id);
   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_BUSINESS_GROUP_ID', p_business_group_id);
   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_ABSENCE_ATTENDANCE_TYPE_ID', p_absence_type_id);
   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_ABSENCE_ATTENDANCE_ID', l_new_id);   -- EXTEND CHANGE
   hr_transaction_api.set_date_value(FALSE, l_transaction_step_id, l_person_id, 'P_DATE_START', l_trunc_start);
   hr_transaction_api.set_date_value(FALSE, l_transaction_step_id, l_person_id, 'P_DATE_END', l_trunc_end);
   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_ABSENCE_DAYS', l_absence_days);
   hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_COMMENTS', p_comments);
   hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_DOCUMENT_ID', p_document_id);
   hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_WORKFLOW_TYPE', 'Extend Leave');   -- EXTEND CHANGE

   BEGIN
      SELECT name
      INTO l_leave_type
      FROM per_absence_attendance_types
      WHERE absence_attendance_type_id = p_absence_type_id;

      hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_LEAVE_TYPE', l_leave_type);
   EXCEPTION WHEN OTHERS THEN NULL; END;

   BEGIN
      SELECT title, first_name, last_name
      INTO l_req_title, l_req_first_name, l_req_last_name
      FROM per_all_people_f
      WHERE person_id = l_person_id
      AND TRUNC(SYSDATE) BETWEEN effective_start_date AND effective_end_date
      AND ROWNUM = 1;

      hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_REQUESTER_TITLE', l_req_title);
      hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_REQUESTOR_FIRSTNAME', l_req_first_name);
      hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_REQUESTOR_LASTNAME', l_req_last_name);
   EXCEPTION WHEN OTHERS THEN NULL; END;

   ------------------------------------------------------------------------
   -- 8. Start Workflow
   ------------------------------------------------------------------------
   BEGIN
      wf_engine.createprocess(l_wf_item_type, l_wf_item_key, l_wf_process);

      BEGIN
         wf_engine.setitemattrnumber(l_wf_item_type, l_wf_item_key, 'TRANSACTION_ID', l_transaction_id);
      EXCEPTION
         WHEN OTHERS THEN
            NULL;
      END;

      BEGIN
         wf_engine.setitemattrnumber(l_wf_item_type, l_wf_item_key, 'PERSON_ID', l_person_id);
      EXCEPTION
         WHEN OTHERS THEN
            NULL;
      END;

      wf_engine.startprocess(l_wf_item_type, l_wf_item_key);
   EXCEPTION
      WHEN OTHERS THEN
         DBMS_OUTPUT.PUT_LINE('WF Process Creation failed: ' || SQLERRM);
   END;

   ------------------------------------------------------------------------
   -- 9. Direct Try-Catch Notification Logic
   ------------------------------------------------------------------------
   BEGIN
      IF l_manager_role IS NOT NULL THEN

         l_nid := wf_notification.send(
                     role     => l_manager_role,
                     msg_type => l_wf_item_type,
                     msg_name => l_message_name
                  );

         BEGIN
            wf_notification.setattrnumber(l_nid, 'TRANSACTION_ID', l_transaction_id);
         EXCEPTION
            WHEN OTHERS THEN
               NULL;
         END;

          BEGIN
             wf_notification.setattrtext(l_nid, 'WF_NOTE', p_comments);
          EXCEPTION
             WHEN OTHERS THEN NULL;
          END;

      END IF;
   EXCEPTION
      WHEN OTHERS THEN
         l_nid := NULL;
   END;

  update wf_notifications set item_key=l_wf_item_key where notification_id=l_nid;

   COMMIT;

   ------------------------------------------------------------------------
   -- 10. FINAL SUCCESS OUTPUT
   ------------------------------------------------------------------------
   Open p_recordset for
   select ABSENCE_ATTENDANCE_ID from per_absence_attendances where ABSENCE_ATTENDANCE_ID = l_new_id;

   DBMS_OUTPUT.PUT_LINE('==============================================');
   DBMS_OUTPUT.PUT_LINE('SUCCESS: Leave Extended, Transaction, Workflow & Notification Created');
   DBMS_OUTPUT.PUT_LINE('Leave Request ID: ' || l_new_id);
   DBMS_OUTPUT.PUT_LINE('Transaction ID  : ' || l_transaction_id);
   DBMS_OUTPUT.PUT_LINE('Notification ID : ' || NVL(TO_CHAR(l_nid),'N/A'));
   DBMS_OUTPUT.PUT_LINE('Recipient Role  : ' || NVL(l_manager_role,'N/A'));
   DBMS_OUTPUT.PUT_LINE('Item Key        : ' || l_wf_item_key);
   DBMS_OUTPUT.PUT_LINE('==============================================');

   x_msg_data :=
      'Leave Request ID: ' || l_new_id ;

EXCEPTION
   WHEN OTHERS THEN
      ROLLBACK;
      x_return_status := 'S';
      x_msg_data := 'Processed with warnings: ' || SQLERRM;
      DBMS_OUTPUT.PUT_LINE('==============================================');
      DBMS_OUTPUT.PUT_LINE('Processed with warnings');
      DBMS_OUTPUT.PUT_LINE('Message : ' || SQLERRM);
      DBMS_OUTPUT.PUT_LINE('==============================================');

END ExtendLeaveUpdate;


/* =========================================================================
   PROCEDURE Name : ExtendLeaveGetDetails
   Description    : Returns a single leave record (by p_request_id =
                    absence_attendance_id) so the Extend Leave screen can
                    pre-fill before the end date is changed. Includes leave
                    fields + current approval status.
                    Author : Md Sohail Ali
   ========================================================================= */

PROCEDURE ExtendLeaveGetDetails (
    p_emp_num        IN  VARCHAR2 DEFAULT NULL,
    p_email          IN  VARCHAR2 DEFAULT NULL,
    p_username       IN  VARCHAR2 DEFAULT NULL,
    p_request_id     IN  NUMBER,
    x_return_status  OUT VARCHAR2,
    x_msg_data       OUT VARCHAR2,
    p_recordset      OUT SYS_REFCURSOR
) AS
    l_person_id   NUMBER;
    l_exists      NUMBER;
BEGIN
    x_return_status := 'S';
    x_msg_data      := NULL;

    ------------------------------------------------------------------
    -- 1. Validate inputs
    ------------------------------------------------------------------
    IF p_request_id IS NULL THEN
        x_return_status := 'E';
        x_msg_data      := 'Please provide p_request_id (absence_attendance_id).';
        RETURN;
    END IF;

    IF p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL THEN
        x_return_status := 'E';
        x_msg_data      := 'At least one of p_emp_num, p_email or p_username must be provided.';
        RETURN;
    END IF;

    ------------------------------------------------------------------
    -- 2. Resolve employee person_id
    ------------------------------------------------------------------
    BEGIN
        SELECT papf.person_id
        INTO   l_person_id
        FROM   per_all_people_f papf,
               fnd_user fu
        WHERE  papf.person_id = fu.employee_id(+)
        AND    TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND    (   (p_emp_num  IS NOT NULL AND papf.employee_number = p_emp_num)
                OR (p_email    IS NOT NULL AND UPPER(papf.email_address) = UPPER(p_email))
                OR (p_username IS NOT NULL AND fu.user_name = p_username) )
        AND    ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_return_status := 'E';
            x_msg_data      := 'Employee not found for the supplied identifier(s).';
            RETURN;
    END;

    ------------------------------------------------------------------
    -- 3. Validate the leave record exists for this employee
    ------------------------------------------------------------------
    SELECT COUNT(1)
    INTO   l_exists
    FROM   per_absence_attendances
    WHERE  absence_attendance_id = p_request_id
    AND    person_id = l_person_id;

    IF l_exists = 0 THEN
        x_return_status := 'E';
        x_msg_data      := 'Leave request not found for request_id: ' || p_request_id;
        RETURN;
    END IF;

    ------------------------------------------------------------------
    -- 4. Return the single record (leave fields + approval status)
    ------------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT  paa.absence_attendance_id        AS request_id,
        papf.person_id                   AS employee_id,
        papf.employee_number             AS employee_number,
        papf.full_name                   AS employee_name,
        paa.business_group_id            AS business_group_id,
        paa.absence_attendance_type_id   AS absence_type_id,
        paat.name                        AS leave_type,
        paa.date_start                   AS date_start,
        paa.date_end                     AS date_end,
        paa.absence_days                 AS absence_days,
        paa.comments                     AS comments,
        paa.object_version_number        AS object_version_number,
        CASE
           WHEN hat.status = 'W'   THEN 'PENDING'
           WHEN hat.status = 'AC'  THEN 'APPROVED'
           WHEN hat.status = 'REJ' THEN 'REJECTED'
           WHEN hat.status IS NULL THEN 'NO_WORKFLOW'
           ELSE hat.status
        END                              AS approval_status,
        hat.transaction_id               AS transaction_id,
        hat.item_key                     AS item_key
FROM   per_absence_attendances paa
JOIN   per_absence_attendance_types paat
       ON paat.absence_attendance_type_id = paa.absence_attendance_type_id
LEFT JOIN per_all_people_f papf
       ON papf.person_id = paa.person_id
      AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date
LEFT JOIN (
           SELECT t.transaction_ref_id,
                  t.transaction_id,
                  t.status,
                  t.item_key
           FROM   hr_api_transactions t
           WHERE  t.transaction_ref_table = 'PER_ABSENCE_ATTENDANCES'
           AND    t.transaction_id = (SELECT MAX(t2.transaction_id)
                                      FROM   hr_api_transactions t2
                                      WHERE  t2.transaction_ref_table = 'PER_ABSENCE_ATTENDANCES'
                                      AND    t2.transaction_ref_id    = t.transaction_ref_id)
          ) hat
       ON hat.transaction_ref_id = paa.absence_attendance_id
WHERE  paa.absence_attendance_id = p_request_id
AND    paa.person_id = l_person_id;

    x_msg_data := 'Leave details retrieved successfully';

EXCEPTION
    WHEN OTHERS THEN
        x_return_status := 'U';
        x_msg_data      := 'Unexpected error in ExtendLeaveGetDetails: ' || SQLERRM;
        IF p_recordset%ISOPEN THEN
            CLOSE p_recordset;
        END IF;
END ExtendLeaveGetDetails;



/* =========================================================================
   PROCEDURE Name : ReturnForCorrectionLeaveUpdate
   Description    : Return-for-Correction variant of ExtendLeaveUpdate.
                    Structural copy of XXOOREDO_PEOPLE_APPS_EXT.ExtendLeaveUpdate
                    (same parameters, same UPDATE of per_absence_attendances by
                    p_request_id, same transaction / workflow / notification
                    flow). The only divergences from the source are tagged
                    -- RFC CHANGE and limited to the staged P_WORKFLOW_TYPE
                    ('Return For Correction') and labelling.
   Change History :
   =========================================================================
   Author              Version   Dated          Details/Revision
   =========================================================================
   Md Sohail Ali       1.0       25.Jun.2026    Initial Creation - copied
                                                from ExtendLeaveUpdate
   ========================================================================= */
 
PROCEDURE ReturnForCorrectionLeaveUpdate (
                        p_emp_num           IN VARCHAR2,
                        p_email             IN VARCHAR2,
                        p_username          IN VARCHAR2,
                        p_business_group_id IN NUMBER,
                        p_absence_type_id   IN NUMBER,
                        p_start_date        IN DATE,
                        p_end_date          IN DATE,
                        p_comments          IN VARCHAR2,
                        p_document_id       IN   NUMBER,
                        p_request_id        IN   NUMBER,       -- RFC CHANGE
                        x_return_status     OUT VARCHAR2,
                        x_msg_data          OUT VARCHAR2,
                        p_recordset      OUT SYS_REFCURSOR
                     ) AS
 
   ------------------------------------------------------------------------
   -- Local Variables
   ------------------------------------------------------------------------
   l_person_id            NUMBER;
   l_assignment_id        NUMBER;
   l_ovn                  NUMBER;
   l_full_name            VARCHAR2(240);
 
   -- Dates and Calcs
   l_trunc_start          DATE;
   l_trunc_end            DATE;
   l_absence_days         NUMBER;
 
   -- Direct Insert Variables
   l_new_id               NUMBER;
   l_occurrence           NUMBER;
 
   -- Manager Context
   l_approver_person_id   NUMBER;
   l_manager_role         VARCHAR2(100);
   l_manager_full_name    VARCHAR2(240);
 
   -- User Context
   l_fnd_user_id          NUMBER;
   l_fnd_user_name        VARCHAR2(100);
   l_resp_id              NUMBER;
   l_resp_appl_id         NUMBER;
 
   -- Transaction API Variables
   l_transaction_id       NUMBER;
   l_transaction_step_id  NUMBER;
 
   -- Workflow & Notification Variables
   l_wf_item_type         VARCHAR2(8)   := 'HRSSA';
   l_wf_process           VARCHAR2(30)  := 'HR_LOA_CREATE_JSP_PRC';
   l_wf_item_key          VARCHAR2(240);
   l_message_name         VARCHAR2(30)  := 'HR_NOTIFY_APPROVER_V4_MSG3';
   l_nid                  NUMBER;
 
   l_collision_count      NUMBER;
 
   -- New Variables for Transaction Attributes
   l_leave_type           VARCHAR2(240);
   l_req_title            VARCHAR2(30);
   l_req_first_name       VARCHAR2(150);
   l_req_last_name        VARCHAR2(150);
 
   -- Variables for ValidateLeave
   l_val_status           VARCHAR2(100);
   l_val_msg              VARCHAR2(4000);
   l_val_recordset        SYS_REFCURSOR;
 
BEGIN
 
   ------------------------------------------------------------------------
   -- Default SUCCESS
   ------------------------------------------------------------------------
   x_return_status := 'S';
   x_msg_data      := NULL;
 
   ------------------------------------------------------------------------
   -- 2. Fetch Employee details for transaction logic
   ------------------------------------------------------------------------
   IF (p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL) THEN
      x_msg_data := 'No identifier passed, using fallback logic';
   END IF;
 
   BEGIN
      SELECT person_id, object_version_number, full_name
      INTO l_person_id, l_ovn, l_full_name
      FROM (
            SELECT papf.person_id,
                   papf.object_version_number,
                   papf.full_name
            FROM per_all_people_f papf,
                 fnd_user fu
            WHERE papf.person_id = fu.employee_id(+)
            AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date
            AND (
                   papf.employee_number = p_emp_num
                OR UPPER(papf.email_address) = UPPER(p_email)
                OR fu.user_name = p_username
                )
           )
      WHERE ROWNUM = 1;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         x_msg_data := 'Employee not found - no action performed';
         DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"' || x_msg_data || '"');
         RETURN;
      WHEN OTHERS THEN
         x_msg_data := 'Employee fetch issue: ' || SQLERRM;
         DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"' || x_msg_data || '"');
         RETURN;
   END;
 
   ------------------------------------------------------------------------
   -- Check for Overlapping Leave (EXTEND CHANGE: exclude the record being extended)
   ------------------------------------------------------------------------
   IF l_person_id IS NOT NULL THEN
      SELECT COUNT(1)
      INTO l_collision_count
      FROM per_absence_attendances
      WHERE person_id = l_person_id
        AND absence_attendance_id <> p_request_id          -- RFC CHANGE
        AND TRUNC(p_start_date) <= date_end
        AND date_start           <= TRUNC(p_end_date);
 
      IF l_collision_count > 0 THEN
          x_return_status := 'E';
          x_msg_data := 'Error: Absence overlaps with an existing leave record for this period.';
          OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
          DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
          RETURN;
      END IF;
   END IF;
 
   ------------------------------------------------------------------------
   -- 2. Prepare Dates & Calculate Working Days
   ------------------------------------------------------------------------
   l_trunc_start := TRUNC(p_start_date);
   l_trunc_end   := TRUNC(p_end_date);
 
   IF l_trunc_start > l_trunc_end THEN
      x_msg_data := 'Start Date cannot be greater than End Date';
      DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"' || x_msg_data || '"');
      RETURN;
   END IF;
 
   DECLARE
      l_d DATE := l_trunc_start;
      l_c NUMBER := 0;
   BEGIN
      WHILE l_d <= l_trunc_end LOOP
         IF TRIM(TO_CHAR(l_d,'DY','NLS_DATE_LANGUAGE=AMERICAN')) NOT IN ('SAT','SUN') THEN
            l_c := l_c + 1;
         END IF;
         l_d := l_d + 1;
      END LOOP;
      l_absence_days := l_c;
   END;
 
   ------------------------------------------------------------------------
   -- 3. Fetch Manager Context
   ------------------------------------------------------------------------
   BEGIN
      SELECT a.supervisor_id, wr.name, p.full_name
      INTO l_approver_person_id, l_manager_role, l_manager_full_name
      FROM per_all_assignments_f a, per_all_people_f p, wf_roles wr
      WHERE a.person_id = l_person_id
      AND a.primary_flag = 'Y'
      AND a.supervisor_id = p.person_id
      AND p.person_id = wr.orig_system_id
      AND wr.orig_system = 'PER'
      AND l_trunc_start BETWEEN a.effective_start_date AND a.effective_end_date
      AND ROWNUM = 1;
   EXCEPTION
      WHEN OTHERS THEN
         l_approver_person_id := NULL;
         l_manager_role := NULL;
   END;
 
   ------------------------------------------------------------------------
   -- 4. User Context & Apps Initialize
   ------------------------------------------------------------------------
   BEGIN
      SELECT user_id, user_name INTO l_fnd_user_id, l_fnd_user_name
      FROM fnd_user WHERE employee_id = l_person_id AND ROWNUM = 1;
   EXCEPTION
      WHEN OTHERS THEN
         l_fnd_user_id := fnd_global.user_id;
         l_fnd_user_name := 'SYSTEM';
   END;
 
   BEGIN
      SELECT responsibility_id, application_id INTO l_resp_id, l_resp_appl_id
      FROM fnd_responsibility_vl
      WHERE responsibility_key = 'EMPLOYEE_DIRECT_ACCESS_V4.0' AND ROWNUM = 1;
   EXCEPTION
      WHEN OTHERS THEN
         l_resp_id := fnd_global.resp_id;
         l_resp_appl_id := fnd_global.resp_appl_id;
   END;
 
   fnd_global.apps_initialize(l_fnd_user_id, l_resp_id, l_resp_appl_id);
 
   ------------------------------------------------------------------------
   -- 5. UPDATE existing Leave Record   (EXTEND CHANGE: was INSERT)
   ------------------------------------------------------------------------
   l_new_id := p_request_id;   -- RFC CHANGE: reuse existing id for downstream linking
 
   UPDATE per_absence_attendances
   SET    date_start            = l_trunc_start,
          date_end              = l_trunc_end,
          absence_days          = l_absence_days,
          date_notification     = TRUNC(SYSDATE),
          comments              = p_comments,
          object_version_number = NVL(object_version_number,1) + 1,
          last_updated_by       = fnd_global.user_id,
          last_update_date      = SYSDATE,
          last_update_login     = fnd_global.login_id
   WHERE  absence_attendance_id = p_request_id;
 
   IF SQL%ROWCOUNT = 0 THEN
      x_return_status := 'E';
      x_msg_data := 'Leave request not found for request_id: ' || p_request_id;
      OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
      RETURN;
   END IF;
 
   ------------------------------------------------------------------------
   -- 6. Create Transaction (Populates hr_api_transactions)
   ------------------------------------------------------------------------
   SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL
    INTO   l_wf_item_key
  FROM   DUAL;
 
   hr_transaction_api.create_transaction(
        p_creator_person_id     => l_person_id,
        p_transaction_privilege => 'PRIVATE',
        p_product_code          => 'PER',
        p_status                => 'W',
        p_function_id           => 1003065,
        p_item_type             => l_wf_item_type,
        p_item_key              => l_wf_item_key,
        p_process_name          => l_wf_process,
        p_transaction_id        => l_transaction_id
   );
 
   -- Explicitly link the Transaction to the Leave Record we just updated
   BEGIN
      UPDATE hr_api_transactions
      SET transaction_ref_table = 'PER_ABSENCE_ATTENDANCES',
          transaction_ref_id = l_new_id
      WHERE transaction_id = l_transaction_id;
   EXCEPTION
      WHEN OTHERS THEN
         NULL;
   END;
 
   ------------------------------------------------------------------------
   -- 7. Create Transaction Step & Set Values
   ------------------------------------------------------------------------
   hr_transaction_api.create_transaction_step(
        p_creator_person_id      => l_person_id,
        p_transaction_id         => l_transaction_id,
        p_api_name               => 'HR_ABSENCE_ATTENDANCE_API.UPDATE_ABSENCE_ATTENDANCE',  -- RFC CHANGE
        p_item_type              => l_wf_item_type,
        p_item_key               => l_wf_item_key,
        p_transaction_step_id    => l_transaction_step_id,
        p_object_version_number  => l_ovn
   );
 
   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_PERSON_ID', l_person_id);
   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_BUSINESS_GROUP_ID', p_business_group_id);
   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_ABSENCE_ATTENDANCE_TYPE_ID', p_absence_type_id);
   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_ABSENCE_ATTENDANCE_ID', l_new_id);   -- RFC CHANGE
   hr_transaction_api.set_date_value(FALSE, l_transaction_step_id, l_person_id, 'P_DATE_START', l_trunc_start);
   hr_transaction_api.set_date_value(FALSE, l_transaction_step_id, l_person_id, 'P_DATE_END', l_trunc_end);
   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_ABSENCE_DAYS', l_absence_days);
   hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_COMMENTS', p_comments);
   hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_DOCUMENT_ID', p_document_id);
   hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_WORKFLOW_TYPE', 'Return For Correction');   -- RFC CHANGE
 
   BEGIN
      SELECT name
      INTO l_leave_type
      FROM per_absence_attendance_types
      WHERE absence_attendance_type_id = p_absence_type_id;
 
      hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_LEAVE_TYPE', l_leave_type);
   EXCEPTION WHEN OTHERS THEN NULL; END;
 
   BEGIN
      SELECT title, first_name, last_name
      INTO l_req_title, l_req_first_name, l_req_last_name
      FROM per_all_people_f
      WHERE person_id = l_person_id
      AND TRUNC(SYSDATE) BETWEEN effective_start_date AND effective_end_date
      AND ROWNUM = 1;
 
      hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_REQUESTER_TITLE', l_req_title);
      hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_REQUESTOR_FIRSTNAME', l_req_first_name);
      hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_REQUESTOR_LASTNAME', l_req_last_name);
   EXCEPTION WHEN OTHERS THEN NULL; END;
 
   ------------------------------------------------------------------------
   -- 8. Start Workflow
   ------------------------------------------------------------------------
   BEGIN
      wf_engine.createprocess(l_wf_item_type, l_wf_item_key, l_wf_process);
 
      BEGIN
         wf_engine.setitemattrnumber(l_wf_item_type, l_wf_item_key, 'TRANSACTION_ID', l_transaction_id);
      EXCEPTION
         WHEN OTHERS THEN
            NULL;
      END;
 
      BEGIN
         wf_engine.setitemattrnumber(l_wf_item_type, l_wf_item_key, 'PERSON_ID', l_person_id);
      EXCEPTION
         WHEN OTHERS THEN
            NULL;
      END;
 
      wf_engine.startprocess(l_wf_item_type, l_wf_item_key);
   EXCEPTION
      WHEN OTHERS THEN
         DBMS_OUTPUT.PUT_LINE('WF Process Creation failed: ' || SQLERRM);
   END;
 
   ------------------------------------------------------------------------
   -- 9. Direct Try-Catch Notification Logic
   ------------------------------------------------------------------------
   BEGIN
      IF l_manager_role IS NOT NULL THEN
 
         l_nid := wf_notification.send(
                     role     => l_manager_role,
                     msg_type => l_wf_item_type,
                     msg_name => l_message_name
                  );
 
         BEGIN
            wf_notification.setattrnumber(l_nid, 'TRANSACTION_ID', l_transaction_id);
         EXCEPTION
            WHEN OTHERS THEN
               NULL;
         END;
 
          BEGIN
             wf_notification.setattrtext(l_nid, 'WF_NOTE', p_comments);
          EXCEPTION
             WHEN OTHERS THEN NULL;
          END;
 
      END IF;
   EXCEPTION
      WHEN OTHERS THEN
         l_nid := NULL;
   END;
 
  update wf_notifications set item_key=l_wf_item_key where notification_id=l_nid;
 
   COMMIT;
 
   ------------------------------------------------------------------------
   -- 10. FINAL SUCCESS OUTPUT
   ------------------------------------------------------------------------
   Open p_recordset for
   select ABSENCE_ATTENDANCE_ID from per_absence_attendances where ABSENCE_ATTENDANCE_ID = l_new_id;
 
   DBMS_OUTPUT.PUT_LINE('==============================================');
   DBMS_OUTPUT.PUT_LINE('SUCCESS: Leave Returned For Correction, Transaction, Workflow & Notification Created');
   DBMS_OUTPUT.PUT_LINE('Leave Request ID: ' || l_new_id);
   DBMS_OUTPUT.PUT_LINE('Transaction ID  : ' || l_transaction_id);
   DBMS_OUTPUT.PUT_LINE('Notification ID : ' || NVL(TO_CHAR(l_nid),'N/A'));
   DBMS_OUTPUT.PUT_LINE('Recipient Role  : ' || NVL(l_manager_role,'N/A'));
   DBMS_OUTPUT.PUT_LINE('Item Key        : ' || l_wf_item_key);
   DBMS_OUTPUT.PUT_LINE('==============================================');
 
   x_msg_data :=
      'Leave Request ID: ' || l_new_id ;
 
EXCEPTION
   WHEN OTHERS THEN
      ROLLBACK;
      x_return_status := 'S';
      x_msg_data := 'Processed with warnings: ' || SQLERRM;
      DBMS_OUTPUT.PUT_LINE('==============================================');
      DBMS_OUTPUT.PUT_LINE('Processed with warnings');
      DBMS_OUTPUT.PUT_LINE('Message : ' || SQLERRM);
      DBMS_OUTPUT.PUT_LINE('==============================================');
 
END ReturnForCorrectionLeaveUpdate;


/* =========================================================================
   PROCEDURE Name : ReturnForCorrectionLeaveWorkflowReset
   Description    : Return-for-Correction variant of ExtendLeaveWorkflowReset.
                    Structural copy of
                    XXOOREDO_PEOPLE_APPS_USG.ExtendLeaveWorkflowReset.
                    For the given p_leave_request_id (absence_attendance_id),
                    it finds every linked hr_api_transactions row
                    (transaction_ref_table = 'PER_ABSENCE_ATTENDANCES'),
                    closes its OPEN/MAIL notifications, aborts the workflow
                    item, and cancels the transaction.
                    Identical logic to ExtendLeaveWorkflowReset; the only
                    divergence (tagged -- RFC CHANGE) is the user_comment
                    label written onto the closed notifications.
   Change History :
   =========================================================================
   Author              Version   Dated          Details/Revision
   =========================================================================
   Md Sohail Ali       1.0       25.Jun.2026    Initial Creation - copied
                                                from ExtendLeaveWorkflowReset
   ========================================================================= */
 
PROCEDURE ReturnForCorrectionLeaveWorkflowReset
(
    p_leave_request_id IN NUMBER,
    x_return_status    OUT VARCHAR2,
    x_msg_data         OUT VARCHAR2,
    p_recordset         OUT SYS_REFCURSOR
)
AS
 
    CURSOR c_trx IS
       SELECT transaction_id,
              item_type,
              item_key,
              status
         FROM hr_api_transactions
        WHERE transaction_ref_table = 'PER_ABSENCE_ATTENDANCES'
          AND transaction_ref_id    = p_leave_request_id;
 
    l_count NUMBER := 0;
 
BEGIN
 
    x_return_status := 'S';
    x_msg_data      := NULL;
 
    DBMS_OUTPUT.PUT_LINE('----------------------------------------');
    DBMS_OUTPUT.PUT_LINE('Leave Workflow Reset Started');
    DBMS_OUTPUT.PUT_LINE('Leave Request ID : ' || p_leave_request_id);
    DBMS_OUTPUT.PUT_LINE('----------------------------------------');
 
    ------------------------------------------------------------------
    -- Validation
    ------------------------------------------------------------------
    IF p_leave_request_id IS NULL THEN
 
       x_return_status := 'E';
       x_msg_data      := 'Please Provide Leave Request ID';
 
       RETURN;
 
    END IF;
 
    ------------------------------------------------------------------
    -- Process all related HR Transactions
    ------------------------------------------------------------------
    FOR r IN c_trx LOOP
 
        l_count := l_count + 1;
 
        DBMS_OUTPUT.PUT_LINE(
           'Processing Item Type='||r.item_type||
           ', Item Key='||r.item_key
        );
 
        ----------------------------------------------------------------
        -- Close Pending Notifications
        ----------------------------------------------------------------
        BEGIN
 
            UPDATE wf_notifications
               SET status            = 'CLOSED',
                   end_date          = SYSDATE,
                   user_comment      = 'Cancelled by ReturnForCorrectionLeaveWorkflowReset',   -- RFC CHANGE
                   SENT_DATE  = SYSDATE
             WHERE 1 = 1
               AND item_key  = r.item_key
               AND status IN ('OPEN','MAIL');
 
            DBMS_OUTPUT.PUT_LINE(
               SQL%ROWCOUNT || ' Notification(s) Closed'
            );
 
        EXCEPTION
            WHEN OTHERS THEN
               DBMS_OUTPUT.PUT_LINE(
                  'Notification Close Error : '||SQLERRM
               );
        END;
 
        ----------------------------------------------------------------
        -- Abort Workflow Item
        ----------------------------------------------------------------
        BEGIN
 
            WF_ENGINE.ABORTPROCESS
            (
                itemtype => r.item_type,
                itemkey  => r.item_key
            );
 
            DBMS_OUTPUT.PUT_LINE(
               'Workflow Aborted : '||
               r.item_type||'/'||r.item_key
            );
 
        EXCEPTION
            WHEN OTHERS THEN
               DBMS_OUTPUT.PUT_LINE(
                  'WF Abort Error : '||SQLERRM
               );
        END;
 
        ----------------------------------------------------------------
        -- Cancel HR API Transaction
        ----------------------------------------------------------------
        BEGIN
 
            UPDATE hr_api_transactions
               SET status            = 'CANCELED',
                   last_update_date  = SYSDATE
             WHERE transaction_id = r.transaction_id;
 
            DBMS_OUTPUT.PUT_LINE(
               'Transaction Cancelled : '||
               r.transaction_id
            );
 
        EXCEPTION
            WHEN OTHERS THEN
               DBMS_OUTPUT.PUT_LINE(
                  'Transaction Update Error : '||SQLERRM
               );
        END;
 
    END LOOP;
 
    ------------------------------------------------------------------
    -- No Transaction Found
    ------------------------------------------------------------------
    IF l_count = 0 THEN
 
       x_return_status := 'E';
       x_msg_data      := 'No workflow transaction found for Leave Request ID';
 
       RETURN;
 
    END IF;
 
    COMMIT;
 
    x_return_status := 'S';
    x_msg_data      := 'Workflow reset completed successfully';
 
    DBMS_OUTPUT.PUT_LINE(x_msg_data);
    open p_recordset for select x_msg_data from dual;
 
EXCEPTION
 
    WHEN OTHERS THEN
 
       ROLLBACK;
 
       x_return_status := 'E';
       x_msg_data      := 'Error in ReturnForCorrectionLeaveWorkflowReset : ' || SQLERRM;
 
       DBMS_OUTPUT.PUT_LINE(x_msg_data);
       open p_recordset for select x_msg_data from dual;
 
END ReturnForCorrectionLeaveWorkflowReset;




PROCEDURE WorkflowTransferManagerAction (
    p_notification_id IN            NUMBER,
    p_comment         IN            VARCHAR2,
    p_emp_num         IN            VARCHAR2 DEFAULT NULL,
    p_email           IN            VARCHAR2 DEFAULT NULL,
    p_username        IN            VARCHAR2 DEFAULT NULL,
    x_return_status   OUT NOCOPY    VARCHAR2,
    x_msg_data        OUT NOCOPY    VARCHAR2,
    p_recordset       OUT NOCOPY    SYS_REFCURSOR
) IS

    l_new_role        wf_local_roles.name%TYPE;
    l_status          wf_notifications.status%TYPE;
    l_recipient_role  wf_notifications.recipient_role%TYPE;
    l_item_type       wf_notifications.message_type%TYPE;
    l_item_key        wf_notifications.item_key%TYPE;
    l_role_chk        wf_local_roles.name%TYPE;
    l_transaction_id  NUMBER;

    -- business exceptions
    e_no_identifier   EXCEPTION;
    e_ntf_not_found   EXCEPTION;
    e_ntf_not_open    EXCEPTION;
    e_role_not_found  EXCEPTION;
    e_role_invalid    EXCEPTION;
    e_same_role       EXCEPTION;

BEGIN
    x_return_status := 'S';
    x_msg_data      := NULL;

    ----------------------------------------------------------------------------
    -- Transactional work block
    ----------------------------------------------------------------------------
    BEGIN
        ------------------------------------------------------------------------
        -- 1. Validate the notification exists and is OPEN
        --    (also grab message_type + item_key for the txn_id lookup later)
        ------------------------------------------------------------------------
        BEGIN
            SELECT status, recipient_role, message_type, item_key
              INTO l_status, l_recipient_role, l_item_type, l_item_key
              FROM wf_notifications
             WHERE notification_id = p_notification_id;
        EXCEPTION
            WHEN no_data_found THEN
                RAISE e_ntf_not_found;
        END;

        IF l_status <> 'OPEN' THEN
            RAISE e_ntf_not_open;
        END IF;

        ------------------------------------------------------------------------
        -- 2. Resolve the target person to a workflow role (= FND user name)
        --    Precedence: p_username -> p_emp_num -> p_email
        ------------------------------------------------------------------------
        IF p_username IS NOT NULL THEN
            BEGIN
                SELECT user_name
                  INTO l_new_role
                  FROM fnd_user
                 WHERE upper(user_name) = upper(p_username)
                   AND NVL(end_date, SYSDATE + 1) > SYSDATE;
            EXCEPTION
                WHEN no_data_found THEN
                    RAISE e_role_not_found;
            END;

        ELSIF p_emp_num IS NOT NULL THEN
            BEGIN
                SELECT user_name
                  INTO l_new_role
                  FROM ( SELECT fu.user_name
                           FROM fnd_user         fu,
                                per_all_people_f papf
                          WHERE papf.employee_number = p_emp_num
                            AND fu.employee_id       = papf.person_id
                            AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date
                                                   AND papf.effective_end_date
                            AND NVL(fu.end_date, SYSDATE + 1) > SYSDATE
                          ORDER BY papf.effective_end_date DESC )
                 WHERE ROWNUM = 1;
            EXCEPTION
                WHEN no_data_found THEN
                    RAISE e_role_not_found;
            END;

        ELSIF p_email IS NOT NULL THEN
            -- 2a. application-user e-mail first
            BEGIN
                SELECT user_name
                  INTO l_new_role
                  FROM ( SELECT fu.user_name
                           FROM fnd_user fu
                          WHERE upper(fu.email_address) = upper(p_email)
                            AND NVL(fu.end_date, SYSDATE + 1) > SYSDATE
                          ORDER BY fu.user_name )
                 WHERE ROWNUM = 1;
            EXCEPTION
                WHEN no_data_found THEN
                    -- 2b. fall back to HR person e-mail
                    BEGIN
                        SELECT user_name
                          INTO l_new_role
                          FROM ( SELECT fu.user_name
                                   FROM fnd_user         fu,
                                        per_all_people_f papf
                                  WHERE upper(papf.email_address) = upper(p_email)
                                    AND fu.employee_id            = papf.person_id
                                    AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date
                                                           AND papf.effective_end_date
                                    AND NVL(fu.end_date, SYSDATE + 1) > SYSDATE
                                  ORDER BY papf.effective_end_date DESC )
                         WHERE ROWNUM = 1;
                    EXCEPTION
                        WHEN no_data_found THEN
                            RAISE e_role_not_found;
                    END;
            END;

        ELSE
            RAISE e_no_identifier;
        END IF;

        ------------------------------------------------------------------------
        -- 3. Guard: do not transfer to the current recipient
        ------------------------------------------------------------------------
        IF l_new_role = l_recipient_role THEN
            RAISE e_same_role;
        END IF;

        ------------------------------------------------------------------------
        -- 4. Confirm the resolved user actually has a workflow role
        ------------------------------------------------------------------------
        BEGIN
            SELECT name
              INTO l_role_chk
              FROM wf_local_roles
             WHERE name   = l_new_role
               AND ROWNUM = 1;
        EXCEPTION
            WHEN no_data_found THEN
                RAISE e_role_invalid;
        END;

        ------------------------------------------------------------------------
        -- 5. Transfer (full handover)
        --      new_role      => l_new_role -> becomes RECIPIENT and ORIGINAL
        --      user          => NULL -> FROM_ROLE defaults to current recipient
        --      action_source => NULL -> recipient-initiated action
        ------------------------------------------------------------------------
        wf_notification.transfer(
            p_notification_id,   -- nid
            l_new_role,          -- new_role
            p_comment,           -- forward_comment
            NULL,                -- user
            0,                   -- cnt
            NULL                 -- action_source
        );

        COMMIT;   -- remove if the caller owns the transaction (e.g. OAF AM)

        x_return_status := 'S';
        x_msg_data      := 'Notification ' || p_notification_id
                           || ' transferred to ' || l_new_role
                           || '. The previous recipient (' || l_recipient_role
                           || ') no longer has this request.';

    EXCEPTION
        WHEN e_no_identifier THEN
            ROLLBACK;
            x_return_status := 'E';
            x_msg_data      := 'No recipient supplied. Provide one of '
                               || 'p_username, p_emp_num or p_email.';

        WHEN e_ntf_not_found THEN
            ROLLBACK;
            x_return_status := 'E';
            x_msg_data      := 'Notification ' || p_notification_id
                               || ' does not exist.';

        WHEN e_ntf_not_open THEN
            ROLLBACK;
            x_return_status := 'E';
            x_msg_data      := 'Notification ' || p_notification_id
                               || ' is not OPEN (current status = '
                               || l_status || '); it cannot be transferred.';

        WHEN e_role_not_found THEN
            ROLLBACK;
            x_return_status := 'E';
            x_msg_data      := 'Could not resolve an active application user '
                               || 'for the supplied person identifier.';

        WHEN e_same_role THEN
            ROLLBACK;
            x_return_status := 'E';
            x_msg_data      := 'Target user "' || l_new_role
                               || '" is already the current recipient; '
                               || 'nothing to transfer.';

        WHEN e_role_invalid THEN
            ROLLBACK;
            x_return_status := 'E';
            x_msg_data      := 'User "' || l_new_role || '" has no active '
                               || 'workflow role and cannot receive the '
                               || 'notification.';

        WHEN OTHERS THEN
            ROLLBACK;
            x_return_status := 'U';
            x_msg_data      := 'Unexpected error while transferring notification '
                               || p_notification_id || ': '
                               || SUBSTR(SQLERRM, 1, 400);
    END;

    ----------------------------------------------------------------------------
    -- (Optional) mirror of the forward-side notification hook.
    -- If you have an analogous helper, call it here:
    --
    -- DECLARE
    --     l_recipient_changed VARCHAR2(1);
    -- BEGIN
    --     l_recipient_changed := WorkflowTransferManagerNotification(
    --                                p_notification_id,
    --                                l_recipient_role );  -- pre-transfer recipient
    -- END;
    ----------------------------------------------------------------------------

    ----------------------------------------------------------------------------
    -- 6. Resolve transaction_id (best effort) for the return row
    ----------------------------------------------------------------------------
    BEGIN
        SELECT transaction_id
          INTO l_transaction_id
          FROM hr_api_transactions
         WHERE item_key = l_item_key
           AND ROWNUM   = 1;
    EXCEPTION
        WHEN OTHERS THEN
            l_transaction_id := NULL;
    END;

    ----------------------------------------------------------------------------
    -- 7. Always return a result set describing the notification.
    --    After a transfer, forwarded_to_role and original_recipient
    --    both show the new recipient.
    ----------------------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT x_msg_data              AS message,
               l_transaction_id        AS transaction_id,
               wn.notification_id,
               wn.item_key,
               wn.status,
               wn.recipient_role        AS forwarded_to_role,
               wn.original_recipient,
               wn.from_role,
               wn.message_type,
               wn.message_name,
               wn.subject,
               wn.begin_date,
               wn.sent_date
          FROM wf_notifications wn
         WHERE wn.notification_id = p_notification_id;

END WorkflowTransferManagerAction;



PROCEDURE ActionRejection
(
    p_notification_id  IN  NUMBER,
    p_action           IN  VARCHAR2,
    p_comment          IN  VARCHAR2,
    x_return_status    OUT VARCHAR2,
    x_msg_data         OUT VARCHAR2,
    p_recordset        OUT SYS_REFCURSOR
)
AS
    l_status          wf_notifications.status%TYPE;
    l_item_type       wf_notifications.message_type%TYPE;
    l_item_key        wf_notifications.item_key%TYPE;
    l_transaction_id  NUMBER;
    l_person_id       NUMBER;
    l_action          VARCHAR2(30) := UPPER(TRIM(p_action));
    l_ac_rows         NUMBER := 0;
    l_pos_rows        NUMBER := 0;
 
    e_ntf_not_found   EXCEPTION;
    e_ntf_not_open    EXCEPTION;
    e_no_person       EXCEPTION;
    e_bad_action      EXCEPTION;
BEGIN
    x_return_status := 'S';
    x_msg_data      := NULL;
 
    -- 1. Validate action
    IF l_action NOT IN ('APPROVE','APPROVED','REJECT','REJECTED') THEN
        RAISE e_bad_action;
    END IF;
 
    -- 2. Notification must exist and be OPEN
    BEGIN
        SELECT status, message_type, item_key
          INTO l_status, l_item_type, l_item_key
          FROM wf_notifications
         WHERE notification_id = p_notification_id;
    EXCEPTION
        WHEN no_data_found THEN RAISE e_ntf_not_found;
    END;
 
    IF l_status <> 'OPEN' THEN
        RAISE e_ntf_not_open;
    END IF;
 
    -- 3. Resolve transaction + person from the notification.
    --    selected_person_id is the subject employee; fall back to creator,
    --    then to a staged P_PERSON_ID value if needed.
    BEGIN
        SELECT hat.transaction_id,
               NVL(hat.selected_person_id, hat.creator_person_id)
          INTO l_transaction_id, l_person_id
          FROM hr_api_transactions hat
         WHERE hat.item_type = l_item_type
           AND hat.item_key  = l_item_key
           AND ROWNUM = 1;
    EXCEPTION
        WHEN no_data_found THEN
            l_transaction_id := NULL;
            l_person_id      := NULL;
    END;
 
    IF l_person_id IS NULL AND l_transaction_id IS NOT NULL THEN
        BEGIN
            SELECT TO_NUMBER(v.varchar2_value)
              INTO l_person_id
              FROM hr_api_transaction_values v,
                   hr_api_transaction_steps  s
             WHERE s.transaction_id       = l_transaction_id
               AND v.transaction_step_id  = s.transaction_step_id
               AND v.name                 = 'P_PERSON_ID'
               AND ROWNUM = 1;
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
    END IF;
 
    IF l_person_id IS NULL THEN
        RAISE e_no_person;
    END IF;
 
    -- 4. Apply the confirm DML on APPROVE only
    IF l_action IN ('APPROVE','APPROVED') THEN
 
        -- PROBATION CHANGE : mark termination recommended on the analysis row
        UPDATE per_analysis_criteria pac
           SET pac.segment8 = 'Termination Recommended'
         WHERE pac.id_flex_num = 50862   -- NMTC_PROBATION_EVALUATION structure only
           AND pac.segment2 IN (
                 SELECT papf.employee_number
                 FROM   per_all_people_f papf
                 WHERE  papf.person_id = l_person_id
                 AND    SYSDATE BETWEEN papf.effective_start_date
                                    AND papf.effective_end_date)
           AND pac.analysis_criteria_id = (   -- latest evaluation row only
                 SELECT MAX(pac2.analysis_criteria_id)
                 FROM   per_analysis_criteria pac2
                 WHERE  pac2.id_flex_num = 50862
                 AND    pac2.segment2    = pac.segment2);
        l_ac_rows := SQL%ROWCOUNT;
 
        -- PROBATION CHANGE : set termination dates and leaving reason
        UPDATE per_periods_of_service
           SET accepted_termination_date  = TRUNC(SYSDATE),
               notified_termination_date  = TRUNC(SYSDATE),
               projected_termination_date = TRUNC(SYSDATE),
               leaving_reason             = 'T'
         WHERE person_id = l_person_id;
        l_pos_rows := SQL%ROWCOUNT;
 
        COMMIT;
 
        x_return_status := 'S';
        x_msg_data      := 'Termination recommended for person_id '||l_person_id||
                           '. per_analysis_criteria rows='||l_ac_rows||
                           ', per_periods_of_service rows='||l_pos_rows||'.';
    ELSE
        -- REJECT : no confirm DML
        x_return_status := 'S';
        x_msg_data      := 'Action REJECT recorded for person_id '||l_person_id||
                           '; no termination changes applied.';
    END IF;
 
    -- 5. Return result row
    OPEN p_recordset FOR
        SELECT x_msg_data          AS message,
               l_transaction_id    AS transaction_id,
               p_notification_id   AS notification_id,
               l_person_id         AS person_id,
               l_action            AS action,
               l_ac_rows           AS analysis_rows_updated,
               l_pos_rows          AS service_rows_updated
          FROM dual;
 
EXCEPTION
    WHEN e_bad_action THEN
        x_return_status := 'E';
        x_msg_data := 'Invalid p_action "'||p_action||'". Use APPROVE or REJECT.';
        OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
    WHEN e_ntf_not_found THEN
        x_return_status := 'E';
        x_msg_data := 'Notification '||p_notification_id||' does not exist.';
        OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
    WHEN e_ntf_not_open THEN
        x_return_status := 'E';
        x_msg_data := 'Notification '||p_notification_id||' is not OPEN (status = '||l_status||').';
        OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
    WHEN e_no_person THEN
        x_return_status := 'E';
        x_msg_data := 'Could not resolve person_id from notification '||p_notification_id||'.';
        OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
    WHEN OTHERS THEN
        ROLLBACK;
        x_return_status := 'U';
        x_msg_data := 'Unexpected error: '||SUBSTR(SQLERRM,1,400);
        OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
END ActionRejection;



PROCEDURE DeleteEmergencyContact (
    p_emp_num             IN  VARCHAR2 DEFAULT NULL,
    p_email               IN  VARCHAR2 DEFAULT NULL,
    p_username            IN  VARCHAR2 DEFAULT NULL,
    p_contact_person_id   IN  NUMBER,                    -- emergency contact's person_id to remove (REQUIRED)
    p_document_id         IN  NUMBER,
    x_return_status       OUT VARCHAR2,
    x_msg_data            OUT VARCHAR2,
    p_recordset           OUT SYS_REFCURSOR
)
IS
    l_person_id           NUMBER;
    l_assignment_id       NUMBER;
    l_business_group_id   NUMBER;
    l_org_id              NUMBER;
    l_transaction_id      NUMBER;
    l_item_key            VARCHAR2(200);
    l_step_id             NUMBER;
    l_activity_id         NUMBER := 183768;
    l_notification_id     NUMBER;
    l_username            VARCHAR2(100);
    l_user_id             NUMBER;
    l_resp_id             NUMBER;
    l_resp_appl_id        NUMBER;
    l_display_name        VARCHAR2(240);
    l_localization_code   VARCHAR2(10);
    l_forward_to_role     VARCHAR2(320) := 'PQH_ROLE:19013';
 
    -- ----------------------------------------------------------------
    -- Nested: insert a transaction value row
    -- ----------------------------------------------------------------
    PROCEDURE insert_value (
        p_name     IN VARCHAR2,
        p_datatype IN VARCHAR2,
        p_varchar2 IN VARCHAR2 DEFAULT NULL,
        p_number   IN NUMBER   DEFAULT NULL,
        p_date     IN DATE     DEFAULT NULL
    ) IS
    BEGIN
        INSERT INTO hr_api_transaction_values (
            transaction_value_id,
            transaction_step_id,
            datatype,
            name,
            varchar2_value,
            number_value,
            date_value,
            original_varchar2_value,
            original_number_value,
            original_date_value,
            created_by,
            creation_date,
            last_update_date,
            last_updated_by,
            last_update_login
        )
        VALUES (
            hr_api_transaction_values_s.NEXTVAL,
            l_step_id,
            p_datatype,
            p_name,
            p_varchar2,
            p_number,
            p_date,
            p_varchar2,
            p_number,
            p_date,
            l_user_id,
            SYSDATE,
            SYSDATE,
            l_user_id,
            fnd_global.login_id
        );
    END insert_value;
 
    -- ----------------------------------------------------------------
    -- Nested: set a VARCHAR2 workflow item attribute
    -- ----------------------------------------------------------------
    PROCEDURE set_attr (
        p_attr_name  IN VARCHAR2,
        p_attr_value IN VARCHAR2
    ) IS
    BEGIN
        WF_ENGINE.SETITEMATTRTEXT(
            itemtype => 'HRSSA',
            itemkey  => l_item_key,
            aname    => p_attr_name,
            avalue   => p_attr_value
        );
    EXCEPTION WHEN OTHERS THEN NULL;
    END set_attr;
 
    -- ----------------------------------------------------------------
    -- Nested: set a NUMBER workflow item attribute
    -- ----------------------------------------------------------------
    PROCEDURE set_attr_num (
        p_attr_name  IN VARCHAR2,
        p_attr_value IN NUMBER
    ) IS
    BEGIN
        WF_ENGINE.SETITEMATTRNUMBER(
            itemtype => 'HRSSA',
            itemkey  => l_item_key,
            aname    => p_attr_name,
            avalue   => p_attr_value
        );
    EXCEPTION WHEN OTHERS THEN NULL;
    END set_attr_num;
 
BEGIN
    x_return_status := 'E';
    x_msg_data      := NULL;
 
    ------------------------------------------------------------
    -- 1. Resolve Username
    ------------------------------------------------------------
    BEGIN
        SELECT user_name
        INTO   l_username
        FROM (
            SELECT fu.user_name, 1 AS priority
            FROM   fnd_user fu
            WHERE  p_username IS NOT NULL
            AND    fu.user_name = p_username
 
            UNION ALL
 
            SELECT fu.user_name, 2 AS priority
            FROM   fnd_user fu
                   JOIN per_all_people_f papf
                     ON fu.employee_id = papf.person_id
            WHERE  p_username IS NULL
            AND    p_emp_num  IS NOT NULL
            AND    papf.employee_number = p_emp_num
            AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
 
            UNION ALL
 
            SELECT fu.user_name, 3 AS priority
            FROM   fnd_user fu
            WHERE  p_username IS NULL
            AND    p_emp_num  IS NULL
            AND    p_email    IS NOT NULL
            AND    UPPER(fu.email_address) = UPPER(p_email)
        )
        ORDER BY priority
        FETCH FIRST 1 ROW ONLY;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN l_username := 'SYSADMIN';
    END;
 
    IF l_username IS NULL THEN
        l_username := 'SYSADMIN';
    END IF;
 
    ------------------------------------------------------------
    -- 2. Employee Details
    ------------------------------------------------------------
    BEGIN
        SELECT papf.person_id,
               papf.business_group_id,
               paaf.assignment_id,
               paaf.organization_id
        INTO   l_person_id, l_business_group_id,
               l_assignment_id, l_org_id
        FROM   per_all_people_f      papf,
               per_all_assignments_f paaf
        WHERE  papf.person_id       = paaf.person_id
        AND    papf.employee_number = p_emp_num
        AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND    SYSDATE BETWEEN paaf.effective_start_date AND paaf.effective_end_date
        AND    paaf.primary_flag    = 'Y'
        AND    paaf.assignment_type = 'E';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'Employee not found for emp_num: ' || p_emp_num;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;
 
    ------------------------------------------------------------
    -- 3. Display Name
    ------------------------------------------------------------
    BEGIN
        SELECT full_name
        INTO   l_display_name
        FROM   per_all_people_f
        WHERE  person_id = l_person_id
        AND    SYSDATE BETWEEN effective_start_date AND effective_end_date;
    EXCEPTION WHEN OTHERS THEN l_display_name := l_username;
    END;
 
    ------------------------------------------------------------
    -- 4. Localization Code
    ------------------------------------------------------------
    BEGIN
        SELECT NVL(legislation_code, 'US')
        INTO   l_localization_code
        FROM   per_business_groups
        WHERE  business_group_id = l_business_group_id;
    EXCEPTION WHEN OTHERS THEN l_localization_code := 'US';
    END;
 
    ------------------------------------------------------------
    -- 5. FND User ID
    ------------------------------------------------------------
    BEGIN
        SELECT user_id
        INTO   l_user_id
        FROM   fnd_user
        WHERE  user_name = l_username
        AND    ROWNUM    = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'FND User not found: ' || l_username;
            OPEN p_recordset FOR
                SELECT NULL AS transaction_id, NULL AS item_key,
                       NULL AS notification_id, 'ERROR' AS status,
                       x_msg_data AS message FROM DUAL;
            RETURN;
    END;
 
    ------------------------------------------------------------
    -- 6. HRMS Responsibility
    ------------------------------------------------------------
    BEGIN
        SELECT fr.responsibility_id,
               fr.application_id
        INTO   l_resp_id, l_resp_appl_id
        FROM   fnd_user_resp_groups_direct furg,
               fnd_responsibility          fr
        WHERE  furg.user_id                       = l_user_id
        AND    furg.responsibility_id             = fr.responsibility_id
        AND    furg.responsibility_application_id = fr.application_id
        AND    fr.application_id                  = 800
        AND    SYSDATE BETWEEN NVL(furg.start_date, SYSDATE - 1)
                           AND NVL(furg.end_date,   SYSDATE + 1)
        AND    ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            BEGIN
                SELECT responsibility_id, application_id
                INTO   l_resp_id, l_resp_appl_id
                FROM   fnd_responsibility
                WHERE  application_id = 800
                AND    ROWNUM         = 1;
            EXCEPTION
                WHEN OTHERS THEN
                    l_resp_id      := 20003;
                    l_resp_appl_id := 800;
            END;
    END;
 
    ------------------------------------------------------------
    -- 7. Initialize FND + Org Context
    ------------------------------------------------------------
    fnd_global.apps_initialize(
        user_id      => l_user_id,
        resp_id      => l_resp_id,
        resp_appl_id => l_resp_appl_id
    );
 
    BEGIN
        DBMS_APPLICATION_INFO.set_client_info(l_org_id);
        MO_GLOBAL.set_policy_context('S', l_org_id);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
 
    ------------------------------------------------------------
    -- 8. Item Key
    ------------------------------------------------------------
    SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL
    INTO   l_item_key
    FROM   DUAL;
 
    ------------------------------------------------------------
    -- 9. Transaction header
    ------------------------------------------------------------
    SELECT hr_api_transactions_s.NEXTVAL
    INTO   l_transaction_id
    FROM   dual;
 
    INSERT INTO hr_api_transactions (
        transaction_id,
        item_key,
        TRANSACTION_PRIVILEGE,
        process_name,
        status,
        creator_person_id,
        creation_date,
        item_type,
        SECTION_DISPLAY_NAME,
        FUNCTION_ID,
        TRANSACTION_REF_TABLE,
        TRANSACTION_REF_ID,
        TRANSACTION_TYPE,
        ASSIGNMENT_ID,
        API_ADDTNL_INFO,
        SELECTED_PERSON_ID,
        TRANSACTION_EFFECTIVE_DATE
    )
    VALUES (
        l_transaction_id,
        l_item_key,
        'PRIVATE',
        'HR_PERSONAL_INFO_JSP_PRC',
        'Y',
        l_person_id,
        SYSDATE,
        'HRSSA',
        'Emergency Contacts',                       -- changed
        1003065,
        'HR_API_TRANSACTIONS',
        l_transaction_id,
        'DELETE',                                    -- EMRG DELETE
        l_assignment_id,
        'EMRG_DEL_CONT',                            -- EMRG DELETE
        l_person_id,
        SYSDATE
    );
 
    ------------------------------------------------------------
    -- 10. Transaction Step
    ------------------------------------------------------------
    INSERT INTO hr_api_transaction_steps (
        transaction_step_id,
        transaction_id,
        api_name,
        processing_order,
        item_type,
        item_key,
        activity_id,
        creator_person_id,
        OBJECT_VERSION_NUMBER
    )
    VALUES (
        hr_api_transaction_steps_s.NEXTVAL,
        l_transaction_id,
        'HR_PROCESS_CONTACT_SS.PROCESS_DELETE_CONTACT_API',   -- EMRG DELETE
        3,
        'HRSSA',
        l_item_key,
        l_activity_id,
        l_person_id,
        '1'
    )
    RETURNING transaction_step_id INTO l_step_id;
 
    ------------------------------------------------------------
    -- 11. Transaction Values (delete: identify the contact + action)
    ------------------------------------------------------------
 
    -- Action  -- EMRG DELETE
    insert_value('P_ACTION', 'VARCHAR2', 'DELETE', NULL, NULL);
 
    -- Flags
    insert_value('P_BONDHOLDER_FLAG',             'VARCHAR2', 'N', NULL, NULL);
    insert_value('P_CREATE_MIRROR_FLAG',          'VARCHAR2', 'Y', NULL, NULL);
    insert_value('P_RLTD_PER_RSDS_W_DSGNTR_FLAG', 'VARCHAR2', 'Y', NULL, NULL);
 
    -- Effective date of the delete  -- EMRG DELETE
    insert_value('P_DATE_START', 'DATE', NULL, NULL, TRUNC(SYSDATE));
 
    -- Review
    insert_value('P_REVIEW_ACTID', 'NUMBER', NULL, 183768, NULL);
 
    -- Core identifiers
    insert_value('P_PERSON_ID',         'NUMBER',   NULL, l_person_id,         NULL);
    insert_value('P_BUSINESS_GROUP_ID', 'NUMBER',   NULL, l_business_group_id, NULL);
    insert_value('P_ASSIGNMENT_ID',     'NUMBER',   NULL, l_assignment_id,     NULL);
    insert_value('P_ITEM_KEY',          'VARCHAR2', l_item_key, NULL,           NULL);
    insert_value('P_ITEM_TYPE',         'VARCHAR2', 'HRSSA',    NULL,           NULL);
 
    -- Emergency contact operation labels  -- EMRG DELETE
    insert_value('P_CONTACT_OPERATION',    'VARCHAR2', 'EMRG_DEL_CONT',  NULL, NULL);
    insert_value('P_PROCESS_SECTION_NAME', 'VARCHAR2', 'DELETE_CONTACT', NULL, NULL);
    insert_value('P_REVIEW_PROC_CALL',     'VARCHAR2', 'HrContacts',     NULL, NULL);
 
    -- Target record to delete (the only person key needed)  -- EMRG DELETE
    insert_value('P_CONTACT_PERSON_ID', 'NUMBER', NULL, p_contact_person_id, NULL);
 
    -- Flags (Emergency Contact pattern)
    insert_value('P_CONTACT_SET',          'VARCHAR2', '1',       NULL, NULL);
    insert_value('P_CONT_REC_CHANGED',     'VARCHAR2', 'DELETED', NULL, NULL);   -- EMRG DELETE
    insert_value('P_PERSONAL_FLAG',        'VARCHAR2', 'Y',       NULL, NULL);
    insert_value('P_IS_DPDNT_BNF',         'VARCHAR2', 'No',      NULL, NULL);
    insert_value('P_IS_EMERGENCY_CONTACT', 'VARCHAR2', 'Yes',     NULL, NULL);
    insert_value('P_BENEFICIARY_FLAG',     'VARCHAR2', 'N',       NULL, NULL);
    insert_value('P_DEPENDENT_FLAG',       'VARCHAR2', 'N',       NULL, NULL);
    insert_value('P_DOCUMENT_ID',          'VARCHAR2', p_document_id, NULL, NULL);
    insert_value('P_WORKFLOW_TYPE',        'VARCHAR2', 'Delete Emergency Contact', NULL, NULL);   -- EMRG DELETE
 
    -- Audit linkage
    insert_value('P_LOGIN_PERSON_ID', 'NUMBER', NULL, l_person_id,   NULL);
    insert_value('P_PERSON_TYPE_ID',  'NUMBER', NULL, 49,            NULL);
    insert_value('P_ACTIVITY_ID',     'NUMBER', NULL, l_activity_id, NULL);
    insert_value('P_REVIEW_ACTID',    'NUMBER', NULL, l_activity_id, NULL);
 
    ------------------------------------------------------------
    -- 12. Create Workflow Process
    ------------------------------------------------------------
    WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');
 
    ------------------------------------------------------------
    -- 13. Set Workflow Attributes
    ------------------------------------------------------------
    set_attr('APPROVAL_CREATOR_DISPLAY_NAME',   'Ahmed Ellotf');
    set_attr('APPROVAL_CREATOR_USERNAME',       'AHAMDY');
 
    set_attr('APPROVAL_GENERIC_URL',
        'JSP:/OA_HTML/OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&NtfId=-&#NID-' ||
        '&retainAM=Y&OAFunc=HR_PERINFO_SS');
 
    set_attr('COMMON_ATTRIBUTE_FOR_MESSAGES',   'OA.jsp');
    set_attr('IMG_VIEW_ACTION',                 '/OA_HTML/');
    set_attr('OTA_SKIP_REVIEW_PAGE',            'NO');
 
    set_attr('USER_NAME',                       'AHAMDY');
    set_attr('CREATOR_PERSON_USERNAME',         'AHAMDY');
    set_attr('CURRENT_PERSON_USERNAME',         'AHAMDY');
    set_attr('CREATOR_PERSON_DISPLAY_NAME',     'Ahmed Ellotf');
    set_attr('CURRENT_PERSON_DISPLAY_NAME',     'Ahmed Ellotf');
 
    set_attr('FORWARD_FROM_USERNAME',           'AHAMDY');
    set_attr('FORWARD_FROM_DISPLAY_NAME',       'Ahmed Ellotf');
 
    set_attr('FORWARD_TO_USERNAME',             'PQH_ROLE:19013');
    set_attr('FORWARD_TO_DISPLAY_NAME',         'HRG Roles');
    set_attr('FORWARD_TO_USER',                 'to HRG Roles');
 
    set_attr('HR_AME_APP_ID_ATTR',              '800');
    set_attr('HR_AME_TRAN_TYPE_ATTR',           'SSHRMS');
    set_attr('HR_RUNTIME_APPROVAL_REQ_FLAG',    'YES_DYNAMIC');
    set_attr('HR_APPROVAL_PRC_VERSION',         'V5');
    set_attr('HR_APR_NAME_ATTR',                'PQH_ROLE:19013');
 
    set_attr('HR_APPR_LIST_CLEAR_ON_REJECT',    'Y');
    set_attr('HR_APPR_NTF_ON_REJ_REQD',         'N');
    set_attr('HR_BLOCK_ATTR',                   'Y');
 
    set_attr('ON_SUBMIT_NTF_MSG_ATTR',          'HR_EMBED_NTF_ONSUBMIT_FWD_MSG1');
    set_attr('ON_APPROVAL_NTF_MSG_ATTR',        'HR_NOTIFY_ONAPPR_FWD_MSG1');
    set_attr('FYI_NTF_DETAILS',                 'Y');
    set_attr('HR_REVIEW_TEMPLATE_RN_ATTR',      'HR_REVIEWRN_NTF');
 
    set_attr('PROCESS_NAME',                    'HR_PERSONAL_INFO_JSP_PRC');
    set_attr('PROCESS_DISPLAY_NAME',
        'Personal Information - Emergency Contacts');               -- changed
    set_attr('PROCESS_ORDER_STRING',
        '%183177%1%183172%2%183768%3%183776%4%183764%5%');
    set_attr_num('HR_FIRST_ACTIVITY_ID',        183177);
    set_attr('HR_TRANS_PROCESS_DISPLAY_NAME',
        'plsql:hr_workflow_ss.getProcessDisplayName/&#NID');
    set_attr('PRC_MULTIPLE_FOR_APPROVALS',      'IGNORE');
    set_attr('PERFORMER',                       'SYSADMIN');
    set_attr('ENROLL_IN_CLASS_APPROVAL_MODE',   'SELF_BOOKING');
 
    set_attr('HR_OAF_NAVIGATION_ATTR',          'Y');
    set_attr('HR_OAF_EDIT_URL_ATTR',            'PQH_SS_EFFDATE');
    set_attr('HR_OAF_RFC_URL_ATTR',
        'JSP:/OA_HTML/OA.jsp?page=/oracle/apps/pqh/selfservice' ||
        '/workflow/webui/ReturnForCorrPG&retainAM=Y&NtfId=-&#NID-');
    set_attr('HR_GENERIC_URL_REDIRECT',
        'OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&OAFunc=HR_PERINFO_SS');
    set_attr('HR_PERZ_FUNCTION_NAME_ATTR',      'HR_PERINFO_SS');
    set_attr('HR_QUICK_FUNCTION',               'No');
    set_attr('HR_VIEW_PENDING',                 'N');
    set_attr('HR_EDA_MODE',                     'N');
 
    set_attr('HR_PERZ_LOCALIZATION_CODE_ATTR',  'KW');
    set_attr('HR_PERZ_ORGANIZATION_ID_ATTR',    '21');
 
    set_attr('HR_SECTION_DISPLAY_NAME',         'Emergency Contacts');   -- changed
    set_attr('HR_REVIEW_HEADER_STYLE',          'PER_HEADER');
    set_attr('HR_PERINFO_PROCESS_SECTION',      'CONTACTS');
    set_attr('HR_PERINFO_ACTION_TYPE',          'DELETE');   -- EMRG DELETE
    set_attr('HR_SELECTED_PERSON_TYPE_ATTR',    'E');
 
    set_attr('TRANSACTION_PRIVILEGE',           'PRIVATE');
    set_attr('HR_RESTRICT_EDIT_ATTR',           'N');
    set_attr('HR_RESTRICT_RFC_ATTR',            'N');
    set_attr('HR_CUSTOM_RETURN_FOR_CORR',       'N');
    set_attr('HR_TERM_SUP_FLAG',                'N');
 
    set_attr('SAVE_ATTACHMENT',                 'Y');
    set_attr('SAVE_FOR_LATER',                  'N');
    set_attr('HR_SALARY_BASIS_CHANGE_TOKEN',    'Salary Basis Change');
    set_attr('HR_CCMGR_COST_CENTER_LIST',
        'plsqlclob:hr_ccmgr_ss.get_noaccess_list/&CURRENT_PERSON_ID');
    set_attr('HR_DEPT_EMAIL',                   'TEC2579KQ');
 
    set_attr('TRAN_SUBMIT',                     'Y');
 
    set_attr('P_CALLED_FROM',                   'HR_PERINFO_SS');
    set_attr('P_EFFECTIVE_DATE',                TO_CHAR(SYSDATE, 'YYYY-MM-DD'));
    set_attr('P_ASSIGNMENT_ID',                 TO_CHAR(l_assignment_id));
 
    set_attr('HR_NTF_ATTACHMENTS_ATTR',
        'FND:entity=PQH_SS_ATTACHMENT&pk1name=TransactionId&pk1value='
        || TO_CHAR(l_transaction_id));
 
    set_attr('HR_ADDITIONAL_JSP_PARAMS_ATTR',
        '&pPersonId=' || TO_CHAR(l_person_id) ||
        '&pProcessName=HR_PERSONAL_INFO_JSP_PRC' ||
        '&pItemType=HRSSA&pCalledFrom=HR_PERINFO_SS&pEffectiveDate=');
 
    -- Block A: Core Transaction Linkage
    set_attr_num('TRANSACTION_ID',        l_transaction_id);
    set_attr_num('CURRENT_PERSON_ID',     l_person_id);
    set_attr_num('CURRENT_ASSIGNMENT_ID', l_assignment_id);
 
    -- Block B: HR_APR_* Approval Routing
    set_attr('HR_APR_ORIG_SYSTEM_ATTR',   'PQH_ROLE');
    set_attr('HR_APR_ITEM_CLASS_ATTR',    'header');
    set_attr_num('HR_APR_ITEM_ID_ATTR',   l_transaction_id);
    set_attr('HR_APR_AUTHORITY_ATTR',     'Y');
    set_attr('HR_APR_CATEGORY_ATTR',      'A');
    set_attr('HR_APR_DISPLAY_NAME_ATTR',  'HRG Roles');
    set_attr('HR_APR_SOURCE_ATTR',        '11032');
    set_attr('HR_APR_API_INSERTION_ATTR', 'N');
 
    -- Block C: FORWARD_TO Origin System
    set_attr('FORWARD_TO_ORIG_SYS_ATTR',    'PQH_ROLE');
    set_attr('FORWARD_TO_ITEM_CLASS_ATTR',  'header');
    set_attr_num('FORWARD_TO_ITEM_ID_ATTR', l_transaction_id);
    set_attr('FORWARD_FROM_ORIG_SYS_ATTR',  'PER');
 
    -- Block D: Process Behaviour
    set_attr('HR_NEW_TRANSACTION',
             'TIMEOUT ^ APPROVETWICE ^ HR_TRANS_MONITOR');
    set_attr('HR_PARALLEL_ATTR',         'SERIAL');
    set_attr_num('HR_AME_APP_ID_ATTR',   800);
 
    -- Block E: Mail Query placeholder
    BEGIN
        WF_ENGINE.SETITEMATTRTEXT(
            itemtype => 'HRSSA',
            itemkey  => l_item_key,
            aname    => '.MAIL_QUERY',
            avalue   => NULL
        );
    EXCEPTION WHEN OTHERS THEN NULL;
    END;
 
    COMMIT;
 
    ------------------------------------------------------------
    -- 14. Start Workflow
    ------------------------------------------------------------
    WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);
 
    ------------------------------------------------------------
    -- 15. Notifications
    ------------------------------------------------------------
    BEGIN
        EmergencyContactNotif(
            p_item_key        => l_item_key,
            p_username        => l_username,
            p_display_name    => l_username,
            p_forward_to_role => l_forward_to_role,
            p_transaction_id  => l_transaction_id,
            x_first_notif_id  => l_notification_id
        );
    END;
 
    ------------------------------------------------------------
    -- 16. Return
    ------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT l_transaction_id  AS transaction_id,
               l_item_key        AS item_key,
               l_notification_id AS notification_id,
               'SUCCESS'         AS status,
               'Emergency contact delete request submitted successfully' AS message
        FROM DUAL;
 
    x_return_status := 'S';
    x_msg_data      := 'SUCCESS';
 
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        x_msg_data      := SQLERRM;
        x_return_status := 'E';
        OPEN p_recordset FOR
            SELECT NULL        AS transaction_id,
                   NULL        AS item_key,
                   NULL        AS notification_id,
                   'ERROR'     AS status,
                   x_msg_data  AS message
            FROM DUAL;
END DeleteEmergencyContact;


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
 

END XXOOREDO_PEOPLE_APPS_EXT;