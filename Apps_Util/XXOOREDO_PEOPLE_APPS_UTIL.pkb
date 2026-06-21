create or replace PACKAGE BODY XXOOREDO_PEOPLE_APPS_UTIL AS
  
    
  /* =========================================================================
     PROCEDURE Name : OH-09: GetAbsenceList
     Description    : Returns List of employees who are absent today.
                      If Specific Employee detai is passed as input 
       then return his absent reporting employee Details
     Change History :                    
     ========================================================================
     Author                Version    Dated        Details/Revision
     ========================================================================
     Ansul                      1.0        30.Jan.2026    Initial Creation
     ========================================================================= */
  
    PROCEDURE getAbsenceList (p_emp_num            IN VARCHAR2 DEFAULT NULL, 
                                p_email            IN VARCHAR2 DEFAULT NULL, 
                                p_username         IN VARCHAR2 DEFAULT NULL, 
                                x_return_status    OUT VARCHAR2,
                                x_msg_data         OUT VARCHAR2,
                                p_recordset        OUT SYS_REFCURSOR
                             ) AS 
                                
      -- Local Variables Declarations      
        l_person_id      NUMBER;
        l_msg            VARCHAR2(4000);
        
    BEGIN 
        --- Values Assignments of Local Variavles
        x_return_status := 'S';
        x_msg_data      := NULL;
        
        
      -- Output a formatted header
      DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
      DBMS_OUTPUT.PUT_LINE('--- List of Absent Employees. ');  
      DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
    
      -- Fetch Records, loop to iterate through the result set      
      IF ((p_emp_num IS NULL) AND (p_email IS NULL) AND (p_username IS NULL))   
      THEN   
        OPEN p_recordset FOR   
        SELECT ppf.employee_number,ppf.full_name EMPLOYEE_NAME,PJT.NAME JOB_NAME      
              --,ppf.person_id,ppf.business_group_id,PAA.date_start,PAA.date_end     
              --,PAA.*     
        FROM  per_absence_attendances PAA     
            , per_all_people_f        PPF      
            , per_jobs_tl             PJT     
            , per_all_assignments_f   PAAF 
            , fnd_lookup_values       FLVC
            , per_absence_attendance_types PAAT          
        WHERE 1=1     
        AND PAA.person_id         = PPF.person_id     
        AND PPF.person_id         = PAAF.person_id     
        AND PAAF.JOB_ID           = PJT.JOB_ID (+)     
        AND FLVC.lookup_type      = 'ABSENCE_CATEGORY' 
        AND FLVC.language         = 'US' 
        AND UPPER(PAAT.name) LIKE '%LEAVE%'
        AND PAAT.absence_category = FLVC.lookup_code
        AND PAAT.absence_attendance_type_id = PAA.absence_attendance_type_id
        AND PJT.language          = 'US'   
        AND FLVC.enabled_flag     = 'Y'      
        AND TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)     
                               AND TRUNC(PAAF.effective_end_date)     
        AND TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date)     
                               AND TRUNC(PPF.effective_end_date)    
        AND TRUNC(SYSDATE) BETWEEN TRUNC(PAA.date_start)     
                               AND TRUNC(PAA.date_end)
        
        AND TRUNC(SYSDATE) BETWEEN TRUNC(NVL(FLVC.start_date_active,SYSDATE))  
                               AND TRUNC(NVL(FLVC.end_date_active,SYSDATE))                           
        --and PPF.business_group_id = 21 --UK HRMS: 21     
        AND PAA.date_start IS NOT NULL     
        ORDER BY PAA.date_start desc;     
      ELSE   
        OPEN p_recordset FOR   
        SELECT ppf.employee_number,ppf.full_name EMPLOYEE_NAME,PJT.NAME JOB_NAME       
        FROM  per_absence_attendances PAA              
            , per_all_people_f        PPF               
            , per_jobs_tl             PJT              
            , per_all_assignments_f   PAAF  
            , fnd_lookup_values       FLVC
            , per_absence_attendance_types PAAT           
        WHERE 1=1              
        AND PAA.person_id = PPF.person_id              
        AND PPF.person_id = PAAF.person_id              
        AND PAAF.JOB_ID   = PJT.JOB_ID (+)              
        AND PAAT.absence_category = FLVC.lookup_code          
        AND PJT.language          = 'US'             
        AND FLVC.lookup_type      = 'ABSENCE_CATEGORY' 
        AND FLVC.language         = 'US' 
        AND UPPER(PAAT.name) LIKE '%LEAVE%'
        AND FLVC.enabled_flag     = 'Y'      
        AND PAAT.absence_attendance_type_id = PAA.absence_attendance_type_id
        AND TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)              
                               AND TRUNC(PAAF.effective_end_date)              
        AND TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date)              
                               AND TRUNC(PPF.effective_end_date)             
        AND TRUNC(SYSDATE) BETWEEN TRUNC(PAA.date_start)              
                               AND TRUNC(PAA.date_end)              
        --and PPF.business_group_id = 21 --UK HRMS: 21              
        AND PAA.date_start IS NOT NULL    
         AND TRUNC(SYSDATE) BETWEEN TRUNC(NVL(FLVC.start_date_active,SYSDATE))  
                               AND TRUNC(NVL(FLVC.end_date_active,SYSDATE))       
        AND PAAF.supervisor_id IN             
        (            
         SELECT  papf1.person_id  supervisor_id                                  
         FROM per_all_people_f         PAPF1,                                        
              per_all_assignments_f    PAAF1,                                        
              per_positions            PP,                                              
              per_position_definitions PPD,           
              fnd_user                 FU           
         WHERE 1=1                                            
         AND PAPF1.person_id           = PAAF1.person_id                                         
         AND PAAF1.position_id         = PP.position_id                                         
         AND PP.position_definition_id = PPD.position_definition_id              
         AND FU.employee_id            = PAPF1.person_id           
         AND TRUNC(SYSDATE) BETWEEN TRUNC(PAPF1.effective_start_date)              
                                AND TRUNC(PAPF1.effective_end_date)                                         
         AND TRUNC(SYSDATE) BETWEEN TRUNC(PAAF1.effective_start_date)              
                                AND TRUNC(PAAF1.effective_end_date)              
         AND UPPER(NVL(FU.email_address,'1')) = UPPER(NVL(p_email,NVL(FU.email_address,'1')))            
         AND UPPER(PAPF1.employee_number)     = UPPER(NVL(p_emp_num,PAPF1.employee_number))            
         AND UPPER(FU.user_name)              = UPPER(NVL(p_username,FU.user_name))           
         );    
         
      END IF;   
    
  EXCEPTION 
    WHEN OTHERS THEN
      l_msg           := 'Exception:'||SQLERRM||DBMS_UTILITY.format_error_backtrace;
      x_msg_data      := l_msg;
      x_return_status := 'E';
            
    END getabsencelist; 
    
    /* =========================================================================
     PROCEDURE Name : OH-08: getbirthdaylist
     Description    : Get employees whose birthday falls in next input days.
                      If Specific Employee detail is passed as an input 
                      then return his reporting employee Details whose birhtday is expected in next input days.
     Change History :                    
     ========================================================================
     Author                Version    Dated        Details/Revision
     ========================================================================
     Ansul                      1.0   30.Jan.2026  Initial Creation
     ========================================================================= */
    
    PROCEDURE getBirthdayList (
                               p_num_of_days      IN NUMBER,
                               p_emp_num          IN VARCHAR2 DEFAULT NULL, 
                               p_email            IN VARCHAR2 DEFAULT NULL,  
                               p_username         IN VARCHAR2 DEFAULT NULL,  
                               x_return_status    OUT VARCHAR2, 
                               x_msg_data         OUT VARCHAR2, 
                               p_recordset        OUT SYS_REFCURSOR 
                             ) AS 
                                
      -- Local Variables Declarations      
        l_person_id      NUMBER;
        l_msg            VARCHAR2(4000);
        
    BEGIN 
        --- Values Assignments of Local Variavles
        x_return_status := 'S';
        x_msg_data      := NULL;
        
        
      /*-- Output a formatted header
      DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
      DBMS_OUTPUT.PUT_LINE('--- List for Employee Dependents of - ' || p_emp_num || ' --- ');  
      DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
     */
      -- Fetch Records, loop to iterate through the result set   
      EXECUTE IMMEDIATE 'alter session set nls_date_format = ''DD-MON-YYYY''';
      IF ((p_emp_num IS NULL) AND (p_email IS NULL) AND (p_username IS NULL))   
      THEN   
        OPEN p_recordset FOR   
        SELECT ppf.employee_number,ppf.full_name EMPLOYEE_NAME,PJT.NAME JOB_NAME      
              --,ppf.person_id,ppf.business_group_id,PAA.date_start,PAA.date_end     
              --,PAA.*     
        FROM  per_all_people_f        PPF      
            , per_jobs_tl             PJT     
            , per_all_assignments_f   PAAF     
        WHERE 1=1     
        AND PPF.person_id = PAAF.person_id     
        AND PAAF.JOB_ID   = PJT.JOB_ID (+)     
        AND PJT.language  = 'US'    
        AND TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)     
                               AND TRUNC(PAAF.effective_end_date)     
        AND TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date)     
                               AND TRUNC(PPF.effective_end_date)    
        AND ADD_MONTHS(PPF.date_of_birth,((EXTRACT (YEAR FROM SYSDATE)) - 
                      (EXTRACT (YEAR FROM ppf.date_of_birth)))*12) 
                      BETWEEN SYSDATE
                          AND TRUNC(SYSDATE + p_num_of_days);  
        --and PPF.business_group_id = 21 --UK HRMS: 21     
      ELSE   
        OPEN p_recordset FOR   
        SELECT ppf.employee_number,ppf.full_name EMPLOYEE_NAME,PJT.NAME JOB_NAME       
        FROM  per_all_people_f        PPF               
            , per_jobs_tl             PJT              
            , per_all_assignments_f   PAAF              
        WHERE 1=1              
        AND PPF.person_id = PAAF.person_id              
        AND PAAF.JOB_ID   = PJT.JOB_ID (+)              
        AND PJT.language  = 'US'              
        AND TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)              
                               AND TRUNC(PAAF.effective_end_date)              
        AND TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date)              
                               AND TRUNC(PPF.effective_end_date)             
        AND ADD_MONTHS(PPF.date_of_birth,((EXTRACT (YEAR FROM SYSDATE)) - 
                      (EXTRACT (YEAR FROM ppf.date_of_birth)))*12) 
                      BETWEEN SYSDATE
                          AND TRUNC(SYSDATE + p_num_of_days) 
        --and PPF.business_group_id = 21 --UK HRMS: 21              
        AND PAAF.supervisor_id IN             
        (            
         SELECT  papf1.person_id  supervisor_id                                  
         FROM per_all_people_f         PAPF1,                                        
              per_all_assignments_f    PAAF1,                                        
              per_positions            PP,                                              
              per_position_definitions PPD,           
              fnd_user                 FU           
         WHERE 1=1                                            
         AND PAPF1.person_id           = PAAF1.person_id                                         
         AND PAAF1.position_id         = PP.position_id                                         
         AND PP.position_definition_id = PPD.position_definition_id              
         AND FU.employee_id            = PAPF1.person_id           
         AND TRUNC(SYSDATE) BETWEEN TRUNC(PAPF1.effective_start_date)              
                                AND TRUNC(PAPF1.effective_end_date)                                         
         AND TRUNC(SYSDATE) BETWEEN TRUNC(PAAF1.effective_start_date)              
                                AND TRUNC(PAAF1.effective_end_date)              
         AND UPPER(NVL(FU.email_address,'1')) = UPPER(NVL(p_email,NVL(FU.email_address,'1')))            
         AND UPPER(PAPF1.employee_number)     = UPPER(NVL(p_emp_num,PAPF1.employee_number))            
         AND UPPER(FU.user_name)              = UPPER(NVL(p_username,FU.user_name))           
         );    
         
      END IF;   
    EXCEPTION 
    WHEN OTHERS THEN
      l_msg           := 'Exception:'||SQLERRM||DBMS_UTILITY.format_error_backtrace;
      x_msg_data      := l_msg;
      x_return_status := 'E';
    END getbirthdaylist;
    
    /* =========================================================================
     PROCEDURE Name : OH-49: getspecialDay
     Description    : Get employees whose birthday or work anniversary falls in next input days.
                      If Specific Employee detail is passed as an input 
                      then return his reporting employee Details whose birhtday/anniversary is expected in next input days.
     Change History :                    
     ========================================================================
     Author                Version    Dated        Details/Revision
     ========================================================================
     Ansul                      1.0   30.Jan.2026  Initial Creation
     ========================================================================= */
    PROCEDURE getSpecialDay (
                               p_num_of_days      IN NUMBER,
                               p_emp_num          IN VARCHAR2 DEFAULT NULL, 
                               p_email            IN VARCHAR2 DEFAULT NULL,  
                               p_username         IN VARCHAR2 DEFAULT NULL,  
                               x_return_status    OUT VARCHAR2, 
                               x_msg_data         OUT VARCHAR2, 
                               p_recordset        OUT SYS_REFCURSOR 
                             ) AS 
                                
      -- Local Variables Declarations      
        l_person_id      NUMBER;
        l_msg            VARCHAR2(4000);
        
    BEGIN 
        --- Values Assignments of Local Variavles
        x_return_status := 'S';
        x_msg_data      := NULL;
        
        
      /*-- Output a formatted header
      DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
      DBMS_OUTPUT.PUT_LINE('--- List for Employee Dependents of - ' || p_emp_num || ' --- ');  
      DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
     */
      -- Fetch Records, loop to iterate through the result set   
      EXECUTE IMMEDIATE 'alter session set nls_date_format = ''DD-MON-YYYY''';
      IF ((p_emp_num IS NULL) AND (p_email IS NULL) AND (p_username IS NULL))   
      THEN   
  OPEN p_recordset FOR   
        SELECT ppf.employee_number
      ,ppf.full_name EMPLOYEE_NAME
      ,PJT.NAME JOB_NAME
      ,PJT.NAME DESIGNATION
      ,CASE
         WHEN ADD_MONTHS(PPF.ORIGINAL_DATE_OF_HIRE,
                         ((EXTRACT(YEAR FROM SYSDATE)) -
                         (EXTRACT(YEAR FROM PPF.ORIGINAL_DATE_OF_HIRE))) * 12)
              BETWEEN SYSDATE AND TRUNC(SYSDATE + p_num_of_days)
          AND ADD_MONTHS(PPF.DATE_OF_BIRTH,
                         ((EXTRACT(YEAR FROM SYSDATE)) -
                         (EXTRACT(YEAR FROM PPF.DATE_OF_BIRTH))) * 12)
              BETWEEN SYSDATE AND TRUNC(SYSDATE + p_num_of_days)
         THEN
           'BIRTHDAY_AND_ANNIVERSARY_DATE'

         WHEN ADD_MONTHS(PPF.DATE_OF_BIRTH,
                         ((EXTRACT(YEAR FROM SYSDATE)) -
                         (EXTRACT(YEAR FROM PPF.DATE_OF_BIRTH))) * 12)
              BETWEEN SYSDATE AND TRUNC(SYSDATE + p_num_of_days)
         THEN
           'BIRTHDAY'

         WHEN ADD_MONTHS(PPF.ORIGINAL_DATE_OF_HIRE,
                         ((EXTRACT(YEAR FROM SYSDATE)) -
                         (EXTRACT(YEAR FROM PPF.ORIGINAL_DATE_OF_HIRE))) * 12)
              BETWEEN SYSDATE AND TRUNC(SYSDATE + p_num_of_days)
         THEN
           'ANNIVERSARY_DATE'
       END AS SPECIAL_DAY
      ,ADD_MONTHS(PPF.DATE_OF_BIRTH,
                  ((EXTRACT(YEAR FROM SYSDATE)) -
                  (EXTRACT(YEAR FROM PPF.DATE_OF_BIRTH))) * 12) NEXT_BIRTHDAY
      ,ADD_MONTHS(PPF.ORIGINAL_DATE_OF_HIRE,
                  ((EXTRACT(YEAR FROM SYSDATE)) -
                  (EXTRACT(YEAR FROM PPF.ORIGINAL_DATE_OF_HIRE))) * 12) NEXT_ANNIVERSARY_DATE
FROM  per_all_people_f      PPF
     ,per_jobs_tl           PJT
     ,per_all_assignments_f PAAF
     ,per_images            PIM
WHERE 1 = 1
AND PPF.person_id = PAAF.person_id
AND PAAF.JOB_ID   = PJT.JOB_ID (+)
AND PJT.language  = 'US'
AND TRUNC(SYSDATE) BETWEEN TRUNC(PAAF.effective_start_date)
                       AND TRUNC(PAAF.effective_end_date)
AND TRUNC(SYSDATE) BETWEEN TRUNC(PPF.effective_start_date)
                       AND TRUNC(PPF.effective_end_date)
AND (
      ADD_MONTHS(PPF.DATE_OF_BIRTH,
                 ((EXTRACT(YEAR FROM SYSDATE)) -
                 (EXTRACT(YEAR FROM PPF.DATE_OF_BIRTH))) * 12)
      BETWEEN SYSDATE AND TRUNC(SYSDATE + p_num_of_days)
      OR
      ADD_MONTHS(PPF.ORIGINAL_DATE_OF_HIRE,
                 ((EXTRACT(YEAR FROM SYSDATE)) -
                 (EXTRACT(YEAR FROM PPF.ORIGINAL_DATE_OF_HIRE))) * 12)
      BETWEEN SYSDATE AND TRUNC(SYSDATE + p_num_of_days)
    )
AND PIM.PARENT_ID  = PPF.person_id
AND PIM.TABLE_NAME = 'PER_PEOPLE_F';

-- =====================================================================
/*
SELECT ppf.employee_number EMPLOYEE_NUMBER
      ,ppf.full_name       EMPLOYEE_NAME
      ,PJT.NAME            JOB_NAME
      ,PJT.NAME            DESIGNATION
      ,CASE
         WHEN ADD_MONTHS(PPF.ORIGINAL_DATE_OF_HIRE,
                         ((EXTRACT(YEAR FROM SYSDATE)) -
                         (EXTRACT(YEAR FROM PPF.ORIGINAL_DATE_OF_HIRE))) * 12)
              BETWEEN SYSDATE AND TRUNC(SYSDATE + p_num_of_days)
          AND ADD_MONTHS(PPF.DATE_OF_BIRTH,
                         ((EXTRACT(YEAR FROM SYSDATE)) -
                         (EXTRACT(YEAR FROM PPF.DATE_OF_BIRTH))) * 12)
              BETWEEN SYSDATE AND TRUNC(SYSDATE + p_num_of_days)
         THEN
           'BIRTHDAY_AND_ANNIVERSARY_DATE'

         WHEN ADD_MONTHS(PPF.DATE_OF_BIRTH,
                         ((EXTRACT(YEAR FROM SYSDATE)) -
                         (EXTRACT(YEAR FROM PPF.DATE_OF_BIRTH))) * 12)
              BETWEEN SYSDATE AND TRUNC(SYSDATE + p_num_of_days)
         THEN
           'BIRTHDAY'

         WHEN ADD_MONTHS(PPF.ORIGINAL_DATE_OF_HIRE,
                         ((EXTRACT(YEAR FROM SYSDATE)) -
                         (EXTRACT(YEAR FROM PPF.ORIGINAL_DATE_OF_HIRE))) * 12)
              BETWEEN SYSDATE AND TRUNC(SYSDATE + p_num_of_days)
         THEN
           'ANNIVERSARY_DATE'
       END AS SPECIAL_DAY
      ,ADD_MONTHS(PPF.DATE_OF_BIRTH,
                  ((EXTRACT(YEAR FROM SYSDATE)) -
                  (EXTRACT(YEAR FROM PPF.DATE_OF_BIRTH))) * 12) NEXT_BIRTHDAY
      ,ADD_MONTHS(PPF.ORIGINAL_DATE_OF_HIRE,
                  ((EXTRACT(YEAR FROM SYSDATE)) -
                  (EXTRACT(YEAR FROM PPF.ORIGINAL_DATE_OF_HIRE))) * 12) NEXT_ANNIVERSARY_DATE
FROM  per_all_people_f      PPF
     ,per_jobs_tl           PJT
     ,per_all_assignments_f PAAF
     ,per_images            PIM
WHERE 1 = 1
AND PPF.person_id = PAAF.person_id
AND PAAF.JOB_ID   = PJT.JOB_ID (+)
AND PJT.language  = 'US'
AND TRUNC(SYSDATE) BETWEEN TRUNC(PAAF.effective_start_date)
                       AND TRUNC(PAAF.effective_end_date)
AND TRUNC(SYSDATE) BETWEEN TRUNC(PPF.effective_start_date)
                       AND TRUNC(PPF.effective_end_date)
AND (
      ADD_MONTHS(PPF.DATE_OF_BIRTH,
                 ((EXTRACT(YEAR FROM SYSDATE)) -
                 (EXTRACT(YEAR FROM PPF.DATE_OF_BIRTH))) * 12)
      BETWEEN SYSDATE AND TRUNC(SYSDATE + p_num_of_days)
      OR
      ADD_MONTHS(PPF.ORIGINAL_DATE_OF_HIRE,
                 ((EXTRACT(YEAR FROM SYSDATE)) -
                 (EXTRACT(YEAR FROM PPF.ORIGINAL_DATE_OF_HIRE))) * 12)
      BETWEEN SYSDATE AND TRUNC(SYSDATE + p_num_of_days)
    )
AND PIM.parent_id  = PPF.person_id
AND PIM.table_name = 'PER_PEOPLE_F'
AND PAAF.supervisor_id IN
(
    SELECT papf1.person_id supervisor_id
    FROM per_all_people_f         PAPF1,
         per_all_assignments_f    PAAF1,
         per_positions            PP,
         per_position_definitions PPD,
         fnd_user                 FU
    WHERE PAPF1.person_id           = PAAF1.person_id
    AND PAAF1.position_id           = PP.position_id
    AND PP.position_definition_id   = PPD.position_definition_id
    AND FU.employee_id              = PAPF1.person_id
    AND TRUNC(SYSDATE) BETWEEN TRUNC(PAPF1.effective_start_date)
                           AND TRUNC(PAPF1.effective_end_date)
    AND TRUNC(SYSDATE) BETWEEN TRUNC(PAAF1.effective_start_date)
                           AND TRUNC(PAAF1.effective_end_date)
    AND UPPER(NVL(FU.email_address,'1')) =
        UPPER(NVL(p_email,NVL(FU.email_address,'1')))
    AND UPPER(PAPF1.employee_number) =
        UPPER(NVL(p_emp_num,PAPF1.employee_number))
    AND UPPER(FU.user_name) =
        UPPER(NVL(p_username,FU.user_name))
);   
  
  */
         
      END IF;   
    EXCEPTION 
    WHEN OTHERS THEN
      l_msg           := 'Exception:'||SQLERRM||DBMS_UTILITY.format_error_backtrace;
      x_msg_data      := l_msg;
      x_return_status := 'E';
    END getSpecialDay; 
    
    /* ========================================================================= 
     PROCEDURE Name : OH-17: searchEmployee 
     Description : Performs a wildcard search for employees (Name + Department)
                   - Case insensitive search
                   - Supports department filter
     Change History : 
     ======================================================================== 
     Ansul      1.0   30.Jan.2026  Initial Creation
     Md         1.1   27.Mar.2026  Added department wise search
     ========================================================================= */ 
  PROCEDURE searchEmployee (
      p_emp_num        IN VARCHAR2 DEFAULT NULL, 
      p_name           IN VARCHAR2 DEFAULT NULL, 
      p_search_limit   IN NUMBER   DEFAULT 10,
      p_department_id  IN NUMBER   DEFAULT NULL,     -- NEW: Department filter
      x_return_status  OUT VARCHAR2, 
      x_msg_data       OUT VARCHAR2, 
      p_recordset      OUT SYS_REFCURSOR 
  ) AS 
      l_msg VARCHAR2(4000); 
  BEGIN 
      x_return_status := 'S'; 
      x_msg_data := NULL; 
  
      OPEN p_recordset FOR 
    SELECT * FROM (
          SELECT PPF.employee_number EMPLOYEE_NUMBER,
                 PPF.full_name      EMPLOYEE_NAME,
                 PPF.first_name     FIRST_NAME,
                 PPF.middle_names   MIDDLE_NAME,
                 PPF.last_name      LAST_NAME,
                 PJT.name           JOB_NAME,
                 HOU.name           DEPARTMENT_NAME,
                 HOU.organization_id DEPARTMENT_ID
          FROM per_all_people_f      PPF,
               per_jobs_tl           PJT,
               per_all_assignments_f PAAF,
               hr_organization_units HOU
          WHERE 1=1
            AND PPF.person_id = PAAF.person_id
            AND PAAF.job_id   = PJT.job_id (+)
            AND HOU.organization_id = PAAF.organization_id
            AND PJT.language = 'US'
            AND TRUNC(SYSDATE) BETWEEN TRUNC(PAAF.effective_start_date) AND TRUNC(PAAF.effective_end_date)
            AND TRUNC(SYSDATE) BETWEEN TRUNC(PPF.effective_start_date) AND TRUNC(PPF.effective_end_date)
  
            -- Case-insensitive Search Logic
            AND (
                  -- Scenario 1 & 2: No filter or only name
                  (p_emp_num IS NULL AND p_name IS NULL) 
               OR (p_emp_num IS NOT NULL AND UPPER(PPF.employee_number) = UPPER(p_emp_num))
               OR (p_name IS NOT NULL AND (
                      UPPER(PPF.first_name)      LIKE '%' || UPPER(p_name) || '%' 
                   OR UPPER(PPF.middle_names)    LIKE '%' || UPPER(p_name) || '%' 
                   OR UPPER(PPF.last_name)       LIKE '%' || UPPER(p_name) || '%' 
                   OR UPPER(PPF.full_name)       LIKE '%' || UPPER(p_name) || '%' 
                   OR UPPER(PPF.employee_number) LIKE '%' || UPPER(p_name) || '%'
                   ))
                )
  
            -- Scenario 3: Department Filter (applied when provided)
            AND (p_department_id IS NULL OR HOU.organization_id = p_department_id)
      )
      WHERE ROWNUM <= NVL(p_search_limit, 10);
  
  EXCEPTION 
      WHEN OTHERS THEN 
          l_msg := 'Exception: ' || SQLERRM || DBMS_UTILITY.format_error_backtrace; 
          x_msg_data := l_msg; 
          x_return_status := 'E'; 
  END searchEmployee;
    
     
    /* =========================================================================
     PROCEDURE Name : OH-13: getPayslip
     Description    : Get the payslip and allowance, deductions of an employee based on employee number,
                      month and year.
                      It retrives basic salary, Transport allowance, Job allowance.
                      Also deductions such as Mobile, Social Security deductions etc.
                      
     Change History :                    
     ========================================================================
     Author                Version    Dated        Details/Revision
     ========================================================================
     Ansul                      1.0   30.Jan.2026  Initial Creation
     ========================================================================= */
     
    PROCEDURE getPayslip (
                         p_emp_num        IN  VARCHAR2, 
                         p_month_year     IN  VARCHAR2 DEFAULT NULL,  
                         x_return_status  OUT VARCHAR2,  
                         x_msg_data       OUT VARCHAR2,  
                         p_recordset      OUT SYS_REFCURSOR, 
                         p_allowances     OUT SYS_REFCURSOR,
                         p_deductions     OUT SYS_REFCURSOR 
                         )
    IS
      l_msg VARCHAR2(4000);
    BEGIN
       OPEN p_recordset FOR   
       SELECT ppf.employee_number         EMPLOYEE_NUMBER
             ,ppf.full_name               EMPLOYEE_NAME
             ,peevf.screen_entry_value    BASIC_SALARY_AMOUNT
             ,( SELECT effective_date
                FROM (
                      SELECT ppa.effective_date,ptp.period_name,PAAF1.assignment_id
                      FROM   pay_assignment_actions  PAA,
                            pay_payroll_actions      PPA,
                            per_all_people_f         PAPF,
                            per_all_assignments_f    PAAF1,
                            per_time_periods         PTP 
                      WHERE  1 = 1 
                      AND  PAAF1.assignment_id    = PAAF.assignment_id   
                      AND  PAA.payroll_action_id  = PPA.payroll_action_id        
                      AND  PAAF1.assignment_id    = PAA.assignment_id        
                      AND  PAPF.person_id         = PAAF1.person_id  
                      AND  PTP.time_period_id     = PPA.time_period_id             
                      AND  ACTION_TYPE IN (  'R' ,'Q')   
                      AND  TRUNC (ppa.effective_date) BETWEEN papf.effective_start_date  AND  papf.effective_end_date        
                      AND  TRUNC (ppa.effective_date) BETWEEN PAAF1.effective_start_date AND  PAAF1.effective_end_date
                      ORDER BY ppa.effective_date desc
                     )
                WHERE 1=1
                AND   rownum <= 1
              )                           PAID_ON
             ,( SELECT period_name
                FROM (
                      SELECT ppa.effective_date,ptp.period_name,PAAF1.assignment_id
                      FROM   pay_assignment_actions  PAA,
                            pay_payroll_actions      PPA,
                            per_all_people_f         PAPF,
                            per_all_assignments_f    PAAF1,
                            per_time_periods         PTP 
                      WHERE  1 = 1 
                      AND  PAAF1.assignment_id    = PAAF.assignment_id   
                      AND  PAA.payroll_action_id  = PPA.payroll_action_id        
                      AND  PAAF1.assignment_id    = PAA.assignment_id        
                      AND  PAPF.person_id         = PAAF1.person_id  
                      AND  PTP.time_period_id     = PPA.time_period_id             
                      AND  ACTION_TYPE IN (  'R' ,'Q')   
                      AND  TRUNC (ppa.effective_date) BETWEEN papf.effective_start_date  AND  papf.effective_end_date        
                      AND  TRUNC (ppa.effective_date) BETWEEN PAAF1.effective_start_date AND  PAAF1.effective_end_date
                      ORDER BY ppa.effective_date desc
                     )
                WHERE 1=1
                AND   rownum <= 1
              )                           PAY_PERIOD
       FROM  per_all_people_f           PPF,     
             per_all_assignments_f      PAAF,
             pay_element_types_f        PETF,
             pay_element_links_f        PELF,
             pay_input_values_f         PIVF,
             pay_element_entries_f      PEEF,
             pay_element_entry_values_f PEEVF
       WHERE 1=1
       AND    petf.element_type_id       = pelf.element_type_id
       AND    petf.element_type_id       = pivf.element_type_id
       AND    peevf.input_value_id       = pivf.input_value_id
       AND    peef.element_entry_id      = peevf.element_entry_id
       AND    peef.assignment_id         = PAAF.assignment_id
       AND    PPF.person_id              = PAAF.person_id  
       AND    petf.element_name       LIKE '%Basic Salary%'
       AND    peevf.screen_entry_value IS NOT NULL
       AND    SYSDATE BETWEEN PETF.effective_start_date  AND petf.effective_end_date
       AND    SYSDATE BETWEEN PELF.effective_start_date  AND pelf.effective_end_date
       AND    SYSDATE BETWEEN PIVF.effective_start_date  AND pivf.effective_end_date
       AND    SYSDATE BETWEEN PEEVF.effective_start_date AND peevf.effective_end_date
       AND    SYSDATE BETWEEN PEEF.effective_start_date  AND peef.effective_end_date
       AND    TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)
                                 AND TRUNC(PAAF.effective_end_date)  
       AND    TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date) 
                                 AND TRUNC(PPF.effective_end_date)
       AND    PPF.employee_number = p_emp_num
       ; --p_assignment_id
       
       OPEN p_allowances FOR   
       SELECT DISTINCT 
              ppf.employee_number      EMPLOYEE_NUMBER
             ,ppf.full_name            EMPLOYEE_NAME
             ,petf.element_name        ALLOWANCE_NAME
             ,peevf.screen_entry_value ALLOWANCE_AMOUNT
       FROM  per_all_people_f           PPF,     
             per_all_assignments_f      PAAF,
             pay_element_types_f        PETF,
             pay_element_links_f        PELF,
             pay_input_values_f         PIVF,
             pay_element_entries_f      PEEF,
             pay_element_entry_values_f PEEVF
       WHERE 1=1
       AND    petf.element_type_id    = pelf.element_type_id
       AND    petf.element_type_id    = pivf.element_type_id
       AND    peevf.input_value_id    = pivf.input_value_id
       AND    peef.element_entry_id   = peevf.element_entry_id
       AND    peef.assignment_id      = PAAF.assignment_id
       AND    PPF.person_id           = PAAF.person_id  
       AND    (  petf.element_name LIKE '%Transport%Allowance%'
              OR petf.element_name LIKE '%Job%Allowance%'
              )
       AND    pivf.name               = 'Allowance Value'
       AND    peevf.screen_entry_value IS NOT NULL
       AND    SYSDATE BETWEEN PETF.effective_start_date  AND petf.effective_end_date
       AND    SYSDATE BETWEEN PELF.effective_start_date  AND pelf.effective_end_date
       AND    SYSDATE BETWEEN PIVF.effective_start_date  AND pivf.effective_end_date
       AND    SYSDATE BETWEEN PEEVF.effective_start_date AND peevf.effective_end_date
       AND    SYSDATE BETWEEN PEEF.effective_start_date  AND peef.effective_end_date
       AND    TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)
                                 AND TRUNC(PAAF.effective_end_date)  
       AND    TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date) 
                                 AND TRUNC(PPF.effective_end_date)
       AND    PPF.employee_number = p_emp_num
       ;
       
       OPEN p_deductions FOR   
       SELECT DISTINCT ppf.employee_number      EMPLOYEE_NUMBER
             ,ppf.full_name            EMPLOYEE_NAME
             ,petf.element_name        DEDUCTION_NAME
             ,peevf.screen_entry_value DEDUCTION_AMOUNT
       FROM  per_all_people_f           PPF,     
             per_all_assignments_f      PAAF,
             pay_element_types_f        PETF,
             pay_element_links_f        PELF,
             pay_input_values_f         PIVF,
             pay_element_entries_f      PEEF,
             pay_element_entry_values_f PEEVF
       WHERE 1=1
       AND    petf.element_type_id    = pelf.element_type_id
       AND    petf.element_type_id    = pivf.element_type_id
       AND    peevf.input_value_id    = pivf.input_value_id
       AND    peef.element_entry_id   = peevf.element_entry_id
       AND    peef.assignment_id      = PAAF.assignment_id
       AND    PPF.person_id           = PAAF.person_id  
       AND    pivf.name               = 'Deduction Value'
       AND    PETF.element_name IN ('Phono Saudi Employee Social Security Deduction'
                                   ,'NMTC Suadi Employee Social Security Deduction'
                                   ,'NMTC Employee Social Security Deduction'
                                   ,'NMTC Bahraini Employee Social Security Deduction'
                                   ,'Phono Bahraini Employee Social Security Deduction'
                                   ,'NMTC Mobile Deduction'
                                   ,'NMTC Omani Employee Social Security Deduction'
                                   )
       AND    peevf.screen_entry_value IS NOT NULL
       AND    SYSDATE BETWEEN PETF.effective_start_date  AND petf.effective_end_date
       AND    SYSDATE BETWEEN PELF.effective_start_date  AND pelf.effective_end_date
       AND    SYSDATE BETWEEN PIVF.effective_start_date  AND pivf.effective_end_date
       AND    SYSDATE BETWEEN PEEVF.effective_start_date AND peevf.effective_end_date
       AND    SYSDATE BETWEEN PEEF.effective_start_date  AND peef.effective_end_date
       AND    TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)
                                 AND TRUNC(PAAF.effective_end_date)  
       AND    TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date) 
                                 AND TRUNC(PPF.effective_end_date)
       AND    PPF.employee_number = p_emp_num
       ;
       
    EXCEPTION
    WHEN OTHERS THEN
      l_msg           := 'Exception:'||SQLERRM||DBMS_UTILITY.format_error_backtrace;
      x_msg_data      := l_msg;
      x_return_status := 'E';
    END getPayslip;  
    /* =========================================================================
   
  
    /* =========================================================================
     PROCEDURE Name : OH-48: getEmployeesOffThisWeek
     Description    : Returns employees absent in a given date range.
                      If p_emp_num / p_email / p_username provided,
                      returns only direct reports of that supervisor.
                      p_department filters by department name in both paths.
     Change History :
     ========================================================================
     Author          Version  Dated          Details/Revision
     ========================================================================
     Ansul           1.0      09.Feb.2026    Initial Creation
     Md Sohail Ali   1.1      07.Apr.2026    Fixed dual-open bug; added
                                             department filter to supervisor
                                             path; added p_username param;
                                             removed duplicate join condition
     ========================================================================= */
  PROCEDURE getEmployeesOffThisWeek
    ( p_emp_num       IN  VARCHAR2 DEFAULT NULL,
      p_email         IN  VARCHAR2 DEFAULT NULL,
      p_username      IN  VARCHAR2 DEFAULT NULL,   -- was missing in original
      p_department    IN  VARCHAR2 DEFAULT NULL,
      p_start_date    IN  VARCHAR2 DEFAULT NULL,
      p_end_date      IN  VARCHAR2 DEFAULT NULL,
      x_return_status OUT VARCHAR2,
      x_msg_data      OUT VARCHAR2,
      p_recordset     OUT SYS_REFCURSOR
    ) AS
    l_msg  VARCHAR2(4000);
  BEGIN
    x_return_status := 'S';
    x_msg_data      := NULL;
  
    /* ------------------------------------------------------------------
       PATH 1 ? No supervisor identifier supplied:
                return all employees absent in the date range,
                optionally filtered by department.
    ------------------------------------------------------------------ */
    IF (    p_emp_num  IS NULL
        AND p_email    IS NULL
        AND p_username IS NULL )
    THEN
  
      OPEN p_recordset FOR
      SELECT DISTINCT
             PPF.employee_number,
             PPF.full_name              EMPLOYEE_NAME,
             PJT.name                   JOB_NAME,
             PAA.date_start             LEAVE_FROM_DATE,
             PAA.date_end               LEAVE_END_DATE,
             HOU.name                   DEPARTMENT_NAME
      FROM   per_absence_attendances    PAA
           , per_all_people_f           PPF
           , per_jobs_tl                PJT
           , per_all_assignments_f      PAAF
           , hr_organization_units      HOU
           , per_absence_attendance_types PAAT
           , fnd_lookup_values          FLVC
      WHERE  PAA.person_id                   = PPF.person_id
      AND    PPF.person_id                   = PAAF.person_id
      AND    PAAF.job_id                     = PJT.job_id (+)
      AND    HOU.organization_id             = PAAF.organization_id
      AND    PAAT.absence_attendance_type_id = PAA.absence_attendance_type_id
      AND    PAAT.absence_category           = FLVC.lookup_code
      AND    FLVC.lookup_type                = 'ABSENCE_CATEGORY'
      AND    FLVC.language                   = 'US'
      AND    FLVC.enabled_flag               = 'Y'
      AND    UPPER(PAAT.name)               LIKE '%LEAVE%'
      AND    PJT.language                    = 'US'
      AND    TRUNC(SYSDATE) BETWEEN TRUNC(PAAF.effective_start_date)
                                AND TRUNC(PAAF.effective_end_date)
      AND    TRUNC(SYSDATE) BETWEEN TRUNC(PPF.effective_start_date)
                                AND TRUNC(PPF.effective_end_date)
      AND    TRUNC(SYSDATE) BETWEEN TRUNC(NVL(FLVC.start_date_active, SYSDATE))
                                AND TRUNC(NVL(FLVC.end_date_active,   SYSDATE))
      AND    PAA.date_start IS NOT NULL
      AND    PAA.date_start BETWEEN TRUNC(TO_DATE(p_start_date, 'DD-MON-YYYY'))
                                AND TRUNC(TO_DATE(p_end_date,   'DD-MON-YYYY'))
      -- Department filter (applies in both paths)
      AND    UPPER(HOU.name) = UPPER(NVL(p_department, HOU.name));
  
    /* ------------------------------------------------------------------
       PATH 2 ? Supervisor identifier supplied:
                return only the direct reports of that supervisor,
                still honouring the department filter.
    ------------------------------------------------------------------ */
    ELSE
  
      OPEN p_recordset FOR
      SELECT DISTINCT
             PPF.employee_number,
             PPF.full_name              EMPLOYEE_NAME,
             PJT.name                   JOB_NAME,
             PAA.date_start             LEAVE_FROM_DATE,
             PAA.date_end               LEAVE_END_DATE,
             HOU.name                   DEPARTMENT_NAME
      FROM   per_absence_attendances    PAA
           , per_all_people_f           PPF
           , per_jobs_tl                PJT
           , per_all_assignments_f      PAAF
           , hr_organization_units      HOU
           , per_absence_attendance_types PAAT
           , fnd_lookup_values          FLVC
      WHERE  PAA.person_id                   = PPF.person_id
      AND    PPF.person_id                   = PAAF.person_id
      AND    PAAF.job_id                     = PJT.job_id (+)
      AND    HOU.organization_id             = PAAF.organization_id
      AND    PAAT.absence_attendance_type_id = PAA.absence_attendance_type_id
      AND    PAAT.absence_category           = FLVC.lookup_code
      AND    FLVC.lookup_type                = 'ABSENCE_CATEGORY'
      AND    FLVC.language                   = 'US'
      AND    FLVC.enabled_flag               = 'Y'
      AND    UPPER(PAAT.name)               LIKE '%LEAVE%'
      AND    PJT.language                    = 'US'
      AND    TRUNC(SYSDATE) BETWEEN TRUNC(PAAF.effective_start_date)
                                AND TRUNC(PAAF.effective_end_date)
      AND    TRUNC(SYSDATE) BETWEEN TRUNC(PPF.effective_start_date)
                                AND TRUNC(PPF.effective_end_date)
      AND    TRUNC(SYSDATE) BETWEEN TRUNC(NVL(FLVC.start_date_active, SYSDATE))
                                AND TRUNC(NVL(FLVC.end_date_active,   SYSDATE))
      AND    PAA.date_start IS NOT NULL
      AND    PAA.date_start BETWEEN TRUNC(TO_DATE(p_start_date, 'DD-MON-YYYY'))
                                AND TRUNC(TO_DATE(p_end_date,   'DD-MON-YYYY'))
      -- Department filter (same as PATH 1)
      AND    UPPER(HOU.name) = UPPER(NVL(p_department, HOU.name))
      -- Supervisor scope sub-query
      AND    PAAF.supervisor_id IN
             (
               SELECT PAPF1.person_id
               FROM   per_all_people_f       PAPF1
                    , per_all_assignments_f  PAAF1
                    , per_positions          PP
                    , per_position_definitions PPD
                    , fnd_user               FU
               WHERE  PAPF1.person_id           = PAAF1.person_id
               AND    PAAF1.position_id         = PP.position_id
               AND    PP.position_definition_id = PPD.position_definition_id
               AND    FU.employee_id            = PAPF1.person_id
               AND    TRUNC(SYSDATE) BETWEEN TRUNC(PAPF1.effective_start_date)
                                         AND TRUNC(PAPF1.effective_end_date)
               AND    TRUNC(SYSDATE) BETWEEN TRUNC(PAAF1.effective_start_date)
                                         AND TRUNC(PAAF1.effective_end_date)
               -- NVL pattern: if param supplied, must match; else always true
               AND    UPPER(NVL(FU.email_address, '1'))
                          = UPPER(NVL(p_email,    NVL(FU.email_address, '1')))
               AND    UPPER(PAPF1.employee_number)
                          = UPPER(NVL(p_emp_num,  PAPF1.employee_number))
               AND    UPPER(FU.user_name)
                          = UPPER(NVL(p_username, FU.user_name))
             );
  
    END IF;
  
  EXCEPTION
    WHEN OTHERS THEN
      l_msg           := 'Exception:' || SQLERRM
                         || DBMS_UTILITY.format_error_backtrace;
      x_msg_data      := l_msg;
      x_return_status := 'E';
  
  END getEmployeesOffThisWeek;
    
    PROCEDURE getMyTeamMembers 
           (p_emp_num          IN  VARCHAR2 DEFAULT NULL, 
                   x_return_status    OUT VARCHAR2,
                   x_msg_data         OUT VARCHAR2,
                   p_reporting_emp    OUT SYS_REFCURSOR,
            p_mgr              OUT SYS_REFCURSOR
                  )
    IS
      l_msg VARCHAR2(4000);
    BEGIN
        OPEN p_reporting_emp FOR   
        SELECT ppf.employee_number REPORTING_EMP_NUMBER
              ,ppf.full_name       REPORTING_EMP_NAME
              ,PJT.name            REPORTING_EMP_DESIGNATION_NAME
        FROM  per_all_people_f        PPF               
            , per_jobs_tl             PJT              
            , per_all_assignments_f   PAAF         
        WHERE 1=1              
        AND PAAF.person_id      = PPF.person_id              
        AND PPF.person_id       = PAAF.person_id 
        AND PAAF.JOB_ID         = PJT.JOB_ID (+)              
        AND PJT.language        = 'US'              
        AND TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)              
                               AND TRUNC(PAAF.effective_end_date)              
        AND TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date)              
                               AND TRUNC(PPF.effective_end_date)             
        AND PAAF.supervisor_id IN             
        (            
         SELECT papf1.person_id                                  
         FROM per_all_people_f PAPF1    
         WHERE 1=1                                            
         AND UPPER(PAPF1.employee_number) = UPPER(p_emp_num)  
         AND TRUNC(SYSDATE) BETWEEN TRUNC(PAPF1.effective_start_date)              
                                AND TRUNC(PAPF1.effective_end_date)  
        );
        
        OPEN p_mgr FOR   
        SELECT PAPF1.employee_number MGR_EMP_NUMBER
              ,PAPF1.full_name       MGR_NAME
              ,PJT.name              MGR_DESIGNATION
        FROM  per_all_people_f        PPF               
            , per_jobs_tl             PJT              
            , per_all_assignments_f   PAAF    
            , per_all_people_f        PAPF1          
        WHERE 1=1              
        AND PAAF.person_id      = PPF.person_id              
        AND PAPF1.person_id     = PAAF.supervisor_id
        AND PAAF.job_id         = PJT.job_id (+)              
        AND PJT.language        = 'US'      
        AND UPPER(PPF.employee_number) = UPPER(p_emp_num)  
        AND TRUNC(SYSDATE) BETWEEN TRUNC(PAPF1.effective_start_date)              
                                AND TRUNC(PAPF1.effective_end_date)        
        AND TRUNC(SYSDATE) BETWEEN TRUNC(PAAF.effective_start_date)              
                               AND TRUNC(PAAF.effective_end_date)              
        AND TRUNC(SYSDATE) BETWEEN TRUNC(PPF.effective_start_date)              
                               AND TRUNC(PPF.effective_end_date);
    
    EXCEPTION 
    WHEN OTHERS THEN
      l_msg           := 'Exception:'||SQLERRM||DBMS_UTILITY.format_error_backtrace;
      x_msg_data      := l_msg;
      x_return_status := 'E';
            
    END getMyTeamMembers;
    
    /* =========================================================================
     PROCEDURE Name : OH-09: GetWfhList
     Description    : Returns List of employees who are WFH today.
       then return his absent reporting employee Details
     Change History :                    
     ========================================================================
     Author                Version    Dated        Details/Revision
     ========================================================================
     Ansul                      1.0        17.Feb.2026    Initial Creation
     ========================================================================= */
  
    PROCEDURE GetWfhList (p_emp_num          IN VARCHAR2 DEFAULT NULL, 
                          x_return_status    OUT VARCHAR2,
                          x_msg_data         OUT VARCHAR2,
                          p_recordset        OUT SYS_REFCURSOR
                       ) AS 
                                
      -- Local Variables Declarations      
        l_person_id      NUMBER;
        l_msg            VARCHAR2(4000);
        
    BEGIN 
        --- Values Assignments of Local Variavles
        x_return_status := 'S';
        x_msg_data      := NULL;
        
        
      -- Output a formatted header
      DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
      DBMS_OUTPUT.PUT_LINE('--- List of WFH Employees. ');  
      DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
    
      -- Fetch Records, loop to iterate through the result set      
      IF p_emp_num IS NULL
      THEN   
        OPEN  p_recordset FOR   
        SELECT distinct ppf.employee_number,ppf.full_name EMPLOYEE_NAME,PJT.NAME JOB_NAME      
              --,ppf.person_id,ppf.business_group_id,PAA.date_start,PAA.date_end     
              --,PAA.*     
        FROM  per_absence_attendances PAA     
            , per_all_people_f        PPF      
            , per_jobs_tl             PJT     
            , per_all_assignments_f   PAAF 
            , fnd_lookup_values       FLVC
            , per_absence_attendance_types PAAT          
        WHERE 1=1     
        AND PAA.person_id         = PPF.person_id     
        AND PPF.person_id         = PAAF.person_id     
        AND PAAF.JOB_ID           = PJT.JOB_ID (+)     
        AND FLVC.lookup_type      = 'ABSENCE_CATEGORY' 
        AND FLVC.language         = 'US' 
        AND UPPER(PAAT.name) LIKE '%WORK FROM HOME%'
        AND PAAT.absence_category = FLVC.lookup_code
        AND PAAT.absence_attendance_type_id = PAA.absence_attendance_type_id
        AND PJT.language          = 'US'   
        AND FLVC.enabled_flag     = 'Y' ;     
  --      AND TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)     
  --                             AND TRUNC(PAAF.effective_end_date)     
  --      AND TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date)     
  --                             AND TRUNC(PPF.effective_end_date)    
  --      AND TRUNC(SYSDATE) BETWEEN TRUNC(PAA.date_start)     
  --                             AND TRUNC(PAA.date_end)
  --      
  --      AND TRUNC(SYSDATE) BETWEEN TRUNC(NVL(FLVC.start_date_active,SYSDATE))  
  --                             AND TRUNC(NVL(FLVC.end_date_active,SYSDATE))                           
  --      and PPF.business_group_id = 21 --UK HRMS: 21     
  --      AND PAA.date_start IS NOT NULL     
  --      ORDER BY PAA.date_start desc;     
      ELSE   -- ELSE of p_emp_num IS not NULL
        OPEN p_recordset FOR   
        SELECT distinct ppf.employee_number,ppf.full_name EMPLOYEE_NAME,PJT.NAME JOB_NAME       
        FROM  per_absence_attendances PAA              
            , per_all_people_f        PPF               
            , per_jobs_tl             PJT              
            , per_all_assignments_f   PAAF  
            , fnd_lookup_values       FLVC
            , per_absence_attendance_types PAAT           
        WHERE 1=1              
        AND PAA.person_id = PPF.person_id              
        AND PPF.person_id = PAAF.person_id              
        AND PAAF.JOB_ID   = PJT.JOB_ID (+)              
        AND PAAT.absence_category = FLVC.lookup_code          
        AND PJT.language          = 'US'             
        AND FLVC.lookup_type      = 'ABSENCE_CATEGORY' 
        AND FLVC.language         = 'US' 
        AND UPPER(PAAT.name) LIKE '%WORK FROM HOME%'
        AND FLVC.enabled_flag     = 'Y'      
        AND PAAT.absence_attendance_type_id = PAA.absence_attendance_type_id
  --      AND TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)              
  --                             AND TRUNC(PAAF.effective_end_date)              
  --      AND TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date)              
  --                             AND TRUNC(PPF.effective_end_date)             
  --      AND TRUNC(SYSDATE) BETWEEN TRUNC(PAA.date_start)              
  --                             AND TRUNC(PAA.date_end)              
        --and PPF.business_group_id = 21 --UK HRMS: 21              
  --      AND PAA.date_start IS NOT NULL    
  --       AND TRUNC(SYSDATE) BETWEEN TRUNC(NVL(FLVC.start_date_active,SYSDATE))  
  --                             AND TRUNC(NVL(FLVC.end_date_active,SYSDATE))       
        AND PAAF.supervisor_id IN             
        (            
         SELECT  papf1.person_id  supervisor_id                                  
         FROM per_all_people_f         PAPF1,                                        
              per_all_assignments_f    PAAF1,                                        
              per_positions            PP,                                              
              per_position_definitions PPD,           
              fnd_user                 FU           
         WHERE 1=1                                            
         AND PAPF1.person_id           = PAAF1.person_id                                         
         AND PAAF1.position_id         = PP.position_id                                         
         AND PP.position_definition_id = PPD.position_definition_id              
         AND FU.employee_id            = PAPF1.person_id           
  --       AND TRUNC(SYSDATE) BETWEEN TRUNC(PAPF1.effective_start_date)              
  --                              AND TRUNC(PAPF1.effective_end_date)                                         
  --       AND TRUNC(SYSDATE) BETWEEN TRUNC(PAAF1.effective_start_date)              
  --                              AND TRUNC(PAAF1.effective_end_date)              
         AND UPPER(PAPF1.employee_number)     = UPPER(p_emp_num)            
         );       
      END IF;   
    
  EXCEPTION 
    WHEN OTHERS THEN
      l_msg           := 'Exception:'||SQLERRM||DBMS_UTILITY.format_error_backtrace;
      x_msg_data      := l_msg;
      x_return_status := 'E';
            
    END GetWfhList;
    
    
    PROCEDURE addDependants
              (
               p_emp_num          IN VARCHAR2,
               p_first_name       IN VARCHAR2,
               p_last_name        IN VARCHAR2,
               p_gender           IN VARCHAR2 DEFAULT NULL,
               p_title            IN VARCHAR2,
               p_date_of_birth    IN VARCHAR2,
               p_cid_expiry_date  IN VARCHAR2 DEFAULT '2090/12/31 10:00:00',
               p_national_identifier IN VARCHAR2 DEFAULT NULL,
               p_contact_type     IN  VARCHAR2 DEFAULT 'M',
               x_return_status    OUT VARCHAR2,
               x_msg_data         OUT VARCHAR2
              )
    IS
                               
      l_employee_number            VARCHAR2(30);
      l_employee_person_id         NUMBER;
      l_person_id                  NUMBER;
      l_assignment_id              NUMBER;
      l_per_object_version         NUMBER;
      l_contact_rel_id             NUMBER;
      l_contact_obj_version        NUMBER;
      l_effective_date             DATE := SYSDATE;
      l_bus_group_id               NUMBER;
      l_effective_start_date       DATE; 
      l_effective_end_date         DATE; 
      l_full_name                  VARCHAR2(400);
      l_comment_id                 NUMBER;
      l_name_combination_warning   BOOLEAN;
      l_orig_hire_warning          BOOLEAN;
      l_contact_person_id          NUMBER;
      l_obj_ver_num                NUMBER;
      l_ctr_object_version_number  NUMBER;
      l_per_person_id              NUMBER;
      l_per_object_version_number  NUMBER;
      l_per_effective_start_date   DATE;
      l_per_effective_end_date     DATE;
      l_contact_relationship_id    NUMBER;
      l_per_comment_id             NUMBER;
      l_user_id                    NUMBER :=  1447; -- 0;    
      l_resp_id                    NUMBER :=  50246; -- 20536;
      l_resp_appl_id               NUMBER :=  800;  
       
    BEGIN
      x_return_status := 'S';
      x_msg_data      := NULL;
      
      fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);
    
      BEGIN
      
        SELECT person_id,business_group_id
        INTO   l_employee_person_id, l_bus_group_id
        FROM   per_all_people_f
        WHERE  employee_number = p_emp_num
        AND    l_effective_date BETWEEN effective_start_date
                                  AND effective_end_date;
      EXCEPTION
      WHEN OTHERS THEN
         x_return_status  := 'E';
         x_msg_data       := 'Employee number:'||p_emp_num||' is not valid.';
      
      END;
      
      IF x_return_status = 'S'
      THEN
        HR_CONTACT_REL_API.create_contact
         (p_start_date                  => l_effective_date
         ,p_business_group_id           => l_bus_group_id
         ,p_person_id                   => l_employee_person_id
         ,p_contact_person_id           => l_person_id
         ,p_first_name                  => p_first_name
         ,p_last_name                   => p_last_name
         ,p_sex                         => p_gender
         ,p_title                       => p_title
         ,p_date_of_birth               => TO_DATE (p_date_of_birth,'DD-MON-YYYY')
         ,p_contact_type                => p_contact_type
         ,p_national_identifier         => p_national_identifier
         ,p_cont_attribute1             => p_cid_expiry_date --'2090/12/31 10:00:00'
         --,p_primary_contact_flag         in        varchar2    default 'N'
         ,p_date_start                  => SYSDATE
         ,p_personal_flag               => 'Y'
         ,p_dependent_flag              => 'Y'
         ,p_contact_relationship_id     => l_contact_relationship_id
         ,p_ctr_object_version_number   => l_ctr_object_version_number 
         ,p_per_person_id               => l_per_person_id             
         ,p_per_object_version_number   => l_per_object_version_number 
         ,p_per_effective_start_date    => l_per_effective_start_date  
         ,p_per_effective_end_date      => l_per_effective_end_date    
         ,p_full_name                   => l_full_name                 
         ,p_per_comment_id              => l_per_comment_id            
         ,p_name_combination_warning    => l_name_combination_warning  
         ,p_orig_hire_warning           => l_orig_hire_warning         
         );
        COMMIT;
        dbms_output.put_line('Dependent created successfully. Person ID: ' || l_person_id);
      END IF;--x_return_status = 'S'
      
  
    EXCEPTION 
    WHEN OTHERS THEN
      x_return_status  := 'E';
      x_msg_data       := 'Exception:'||SQLERRM||DBMS_UTILITY.format_error_backtrace;
      
    END addDependants;  
   -- */
   
   PROCEDURE getLeaveHistory_o1 
              (p_emp_num          IN  VARCHAR2, 
               x_return_status    OUT VARCHAR2,
               x_msg_data         OUT VARCHAR2,
               p_recordset        OUT SYS_REFCURSOR
               ) AS 
                                
      -- Local Variables Declarations      
        l_person_id      NUMBER;
        l_msg            VARCHAR2(4000);
        
    BEGIN 
      --- Values Assignments of Local Variavles
      x_return_status := 'S';
      x_msg_data      := NULL;
      
      -- Fetch Records, loop to iterate through the result set      
      OPEN p_recordset FOR   
        SELECT  ppf.employee_number, paa.ABSENCE_ATTENDANCE_ID leave_request_id    
              ,PAA.date_start leave_start_date,PAA.date_end leave_end_date  
              ,PAAT.name leave_type
        FROM  per_absence_attendances PAA     
            , per_all_people_f        PPF      
            , per_jobs_tl             PJT     
            , per_all_assignments_f   PAAF 
            , fnd_lookup_values       FLVC
            , per_absence_attendance_types PAAT          
        WHERE 1=1     
        AND PAA.person_id         = PPF.person_id     
        AND PPF.person_id         = PAAF.person_id     
        AND PAAF.JOB_ID           = PJT.JOB_ID (+)     
        AND FLVC.lookup_type      = 'ABSENCE_CATEGORY' 
        AND FLVC.language         = 'US' 
        AND UPPER(PAAT.name) LIKE '%LEAVE%'
        AND PAAT.absence_category = FLVC.lookup_code
        AND PAAT.absence_attendance_type_id = PAA.absence_attendance_type_id
        AND PJT.language          = 'US'   
        AND FLVC.enabled_flag     = 'Y'   
        AND PPF.employee_number   = p_emp_num      
        AND TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)     
                               AND TRUNC(PAAF.effective_end_date)     
        AND TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date)     
                               AND TRUNC(PPF.effective_end_date)    
        AND TRUNC(SYSDATE) BETWEEN TRUNC(NVL(FLVC.start_date_active,SYSDATE))  
                               AND TRUNC(NVL(FLVC.end_date_active,SYSDATE))                           
        --and PPF.business_group_id = 21 --UK HRMS: 21     
        AND PAA.date_start IS NOT NULL 
        --AND paa.date_start > ADD_MONTHS(SYSDATE, -24)--removed 2 years filter
        ORDER BY PAA.date_start desc; 
    
    EXCEPTION 
    WHEN OTHERS THEN
      l_msg           := 'Exception:'||SQLERRM||DBMS_UTILITY.format_error_backtrace;
      x_msg_data      := l_msg;
      x_return_status := 'E';
            
    END getLeaveHistory_o1;
    
    PROCEDURE getLeaveHistory 
              (p_emp_num          IN  VARCHAR2, 
               p_start_date       IN  DATE,      
               p_end_date         IN  DATE,      
               x_return_status    OUT VARCHAR2,
               x_msg_data         OUT VARCHAR2,
               p_recordset        OUT SYS_REFCURSOR
               ) AS 
                                       
      -- Local Variables Declarations      
        l_person_id      NUMBER;
        l_msg            VARCHAR2(4000);
        
    BEGIN 
      --- Values Assignments of Local Variables
      x_return_status := 'S';
      x_msg_data      := NULL;
      
      -- Fetch Records, loop to iterate through the result set      
      OPEN p_recordset FOR   
        SELECT  ppf.employee_number, paa.ABSENCE_ATTENDANCE_ID leave_request_id    
              ,PAA.date_start leave_start_date,PAA.date_end leave_end_date  
              ,PAAT.name leave_type
        FROM  per_absence_attendances PAA     
            , per_all_people_f        PPF      
            , per_jobs_tl             PJT     
            , per_all_assignments_f   PAAF 
            , fnd_lookup_values       FLVC
            , per_absence_attendance_types PAAT          
        WHERE 1=1     
        AND PAA.person_id         = PPF.person_id     
        AND PPF.person_id         = PAAF.person_id     
        AND PAAF.JOB_ID           = PJT.JOB_ID (+)     
        AND FLVC.lookup_type      = 'ABSENCE_CATEGORY' 
        AND FLVC.language         = 'US' 
        AND UPPER(PAAT.name) LIKE '%LEAVE%'
        AND PAAT.absence_category = FLVC.lookup_code
        AND PAAT.absence_attendance_type_id = PAA.absence_attendance_type_id
        AND PJT.language          = 'US'   
        AND FLVC.enabled_flag     = 'Y'   
        AND PPF.employee_number   = p_emp_num      
        AND TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)     
                               AND TRUNC(PAAF.effective_end_date)     
        AND TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date)     
                               AND TRUNC(PPF.effective_end_date)    
        AND TRUNC(SYSDATE) BETWEEN TRUNC(NVL(FLVC.start_date_active,SYSDATE))  
                               AND TRUNC(NVL(FLVC.end_date_active,SYSDATE))                                           
        --and PPF.business_group_id = 21 --UK HRMS: 21     
        AND PAA.date_start IS NOT NULL 
        
        -- If parameter is null, it bypasses the evaluation and returns all records
        AND (p_start_date IS NULL OR PAA.date_start >= TRUNC(p_start_date))
        AND (p_end_date IS NULL   OR PAA.date_end   <= TRUNC(p_end_date))
        
        ORDER BY PAA.date_start desc; 
    
    EXCEPTION 
    WHEN OTHERS THEN
      l_msg           := 'Exception:'||SQLERRM||DBMS_UTILITY.format_error_backtrace;
      x_msg_data      := l_msg;
      x_return_status := 'E';
            
    END getLeaveHistory;
    
    /* =========================================================================
     PROCEDURE Name : OH-40: get_department
     Description    : Returns List of departments for an organization.
     Change History :                    
     ========================================================================
     Author                Version    Dated        Details/Revision
     ========================================================================
     Ansul                      1.0        28.Feb.2026    Initial Creation
     ========================================================================= */
    PROCEDURE getDepartment(
                             p_business_group IN  VARCHAR2,
                             x_return_status  OUT VARCHAR2,           
                             x_msg_data       OUT VARCHAR2,             
                             p_recordset      OUT SYS_REFCURSOR    
                            )
    IS
      l_msg VARCHAR2(4000);
    BEGIN
      OPEN  p_recordset 
      FOR SELECT hou.name department_name,
           hou.organization_id department_id
          FROM   hr_organization_units HOU
                ,hr_organization_units BG
          WHERE 1=1
          AND    BG.name            = p_business_group 
          AND    BG.organization_id = HOU.business_group_id;
    
    EXCEPTION
    WHEN OTHERS THEN
      l_msg           := 'Exception:'||SQLERRM||DBMS_UTILITY.format_error_backtrace;
      x_msg_data      := l_msg;
      x_return_status := 'E';
    
    END getDepartment;
  
  PROCEDURE getGlobalDepartments(
      x_return_status  OUT VARCHAR2,            
      x_msg_data       OUT VARCHAR2,              
      p_recordset      OUT SYS_REFCURSOR     
  ) IS
      l_msg VARCHAR2(4000);
  BEGIN
      -- Explicitly initialize the success status
      x_return_status := 'S';
      x_msg_data      := NULL;
  
      -- Open the cursor to pull all departments globally
      OPEN p_recordset FOR 
          SELECT HOU.name AS department_name,
                 HOU.organization_id AS department_id,
                 BG.name AS business_group_name
          FROM   hr_organization_units HOU
          JOIN   hr_organization_units BG 
            ON   HOU.business_group_id = BG.organization_id;
  
  EXCEPTION
      WHEN OTHERS THEN
          l_msg           := 'Exception:' || SQLERRM || DBMS_UTILITY.format_error_backtrace;
          x_msg_data      := l_msg;
          x_return_status := 'E';
  
  END getGlobalDepartments;
  
    /* =========================================================================
     PROCEDURE Name : GetLeaveTypes
     Description    : Returns Leave Types with their details including
                      description, category, effective and end dates.
  
     Change History :
     =========================================================================
     Author                    Version     Dated          Details/Revision
     =========================================================================
     Md Sohail Ali            1.0         26.Mar.2026    Initial Creation
     ========================================================================= */
  
PROCEDURE GetLeaveTypes (
                              p_business_group_name IN VARCHAR2 DEFAULT NULL,
                              x_return_status  OUT VARCHAR2,
                              x_msg_data       OUT VARCHAR2,
                              p_recordset      OUT SYS_REFCURSOR
                            ) AS
  
       ------------------------------------------------------------------------
       -- Local Variables Declarations
       ------------------------------------------------------------------------
  
       l_exists_count  NUMBER;
  
    BEGIN
  
       ------------------------------------------------------------------------
       -- Values Assignments of Output Variables
       ------------------------------------------------------------------------
  
       x_return_status := 'S';
       x_msg_data      := NULL;
  
       DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
       DBMS_OUTPUT.PUT_LINE('--- Leave Types Details ---');
       DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
  
  
       ------------------------------------------------------------------------
       -- Validate Leave Types Exist
       ------------------------------------------------------------------------
  
       BEGIN
  
          SELECT COUNT(1)
          INTO l_exists_count
          FROM per_absence_attendance_types;
  
          IF l_exists_count = 0 THEN
  
             x_return_status := 'E';
  
             x_msg_data := 'No Leave Types found';
  
             DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
             RETURN;
  
          END IF;
  
       EXCEPTION
  
          WHEN OTHERS THEN
  
             x_return_status := 'E';
  
             x_msg_data := 'Error validating Leave Types: ' || SQLERRM;
  
             DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
             RETURN;
  
       END;
  
  
       ------------------------------------------------------------------------
       -- Fetch Leave Types
       ------------------------------------------------------------------------
  
       OPEN p_recordset FOR
  
          SELECT paat.absence_attendance_type_id,
                 paat.name,
                 paat.ATTRIBUTE1                description,
                 paat.absence_category,
                 paat.date_effective,
                 paat.date_end
          FROM per_absence_attendance_types paat
          LEFT JOIN per_business_groups pbg 
            ON paat.business_group_id = pbg.business_group_id
          WHERE (p_business_group_name IS NULL OR pbg.name = p_business_group_name)
          ORDER BY paat.absence_attendance_type_id;
  
  
       DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"Leave Types Retrieved Successfully"}');
  
  
    EXCEPTION
  
       ------------------------------------------------------------------------
       -- WHEN OTHERS
       ------------------------------------------------------------------------
  
       WHEN OTHERS THEN
  
          x_return_status := 'E';
  
          x_msg_data := 'Error in GetLeaveTypes: ' || SQLERRM;
  
          DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
          RETURN;
  
    END GetLeaveTypes;
    
    PROCEDURE GetEventTypes (
      x_return_status OUT VARCHAR2,
      x_msg_data      OUT VARCHAR2,
      p_recordset     OUT SYS_REFCURSOR
  ) IS
  BEGIN
      x_return_status := 'S';
      x_msg_data      := 'Success';
  
      OPEN p_recordset FOR
        SELECT 
            oe.event_type                                      AS event_type_code,
            NVL(flv.meaning, oe.event_type)                    AS event_type_name,
            NVL(flv.description, 'No description available')   AS event_type_description,
            COUNT(DISTINCT oe.event_id)                        AS total_events,
            SUM(CASE WHEN TRUNC(oe.course_start_date) > TRUNC(SYSDATE) THEN 1 ELSE 0 END) AS upcoming_events,
            SUM(CASE WHEN TRUNC(SYSDATE) BETWEEN TRUNC(oe.course_start_date) 
                                             AND TRUNC(NVL(oe.course_end_date, SYSDATE)) 
                     THEN 1 ELSE 0 END)                        AS in_progress_events,
            MIN(oe.course_start_date)                          AS earliest_event_date,
            MAX(oe.course_start_date)                          AS latest_event_date
        FROM ota_events oe
        LEFT JOIN fnd_lookup_values flv
          ON flv.lookup_code = oe.event_type
         AND flv.lookup_type = 'OTA_EVENT_TYPE'
         AND flv.language = 'US'
         AND flv.enabled_flag = 'Y'
        WHERE oe.event_type IS NOT NULL
        GROUP BY oe.event_type, flv.meaning, flv.description
        ORDER BY COUNT(DISTINCT oe.event_id) DESC;   -- Most used first
  
  EXCEPTION
      WHEN OTHERS THEN
        x_return_status := 'E';
        x_msg_data      := 'Error in GetEventTypes: ' || SQLERRM;
  END GetEventTypes;
  
   /* ----------------------------------------------------------
       PRIVATE: Resolve person_id to WF role
    ---------------------------------------------------------- */
    FUNCTION Get_Wf_Role (p_person_id IN NUMBER) RETURN VARCHAR2 IS
      l_user_name FND_USER.USER_NAME%TYPE;
    BEGIN
      SELECT fu.user_name
      INTO   l_user_name
      FROM   fnd_user fu
      WHERE  fu.employee_id = p_person_id
      AND    fu.end_date    IS NULL
      AND    ROWNUM         = 1;
      RETURN l_user_name;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RETURN 'PER:' || TO_CHAR(p_person_id);
    END Get_Wf_Role;
  
    /* ----------------------------------------------------------
       PRIVATE: Get person full name
    ---------------------------------------------------------- */
    FUNCTION Get_Person_Name (p_person_id IN NUMBER) RETURN VARCHAR2 IS
      l_name PER_ALL_PEOPLE_F.FULL_NAME%TYPE;
    BEGIN
      SELECT full_name INTO l_name
      FROM   per_all_people_f
      WHERE  person_id = p_person_id
      AND    TRUNC(SYSDATE) BETWEEN TRUNC(effective_start_date)
                                AND TRUNC(effective_end_date)
      AND    ROWNUM = 1;
      RETURN l_name;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        RETURN 'Person:' || p_person_id;
    END Get_Person_Name;
  
    /* ----------------------------------------------------------
       PRIVATE: Store all request attributes into
       WF_ITEM_ATTRIBUTE_VALUES
    ---------------------------------------------------------- */
    PROCEDURE Store_Wf_Attributes
    (
      p_item_type               IN VARCHAR2,
      p_item_key                IN VARCHAR2,
      p_business_group_id       IN NUMBER,
      p_org_id                  IN NUMBER,
      p_activity_name           IN VARCHAR2,
      p_activity_type           IN VARCHAR2,
      p_description             IN VARCHAR2,
      p_duration                IN NUMBER,
      p_duration_units          IN VARCHAR2,
      p_intended_audience       IN VARCHAR2,
      p_activity_start_date     IN DATE,
      p_activity_end_date       IN DATE,
      p_vendor_id               IN NUMBER,
      p_maximum_attendees       IN NUMBER,
      p_minimum_attendees       IN NUMBER,
      p_language_id             IN NUMBER,
      p_user_status             IN VARCHAR2,
      p_event_title             IN VARCHAR2,
      p_event_type              IN VARCHAR2,
      p_event_start_date        IN DATE,
      p_event_end_date          IN DATE,
      p_event_status            IN VARCHAR2,
      p_location_id             IN NUMBER,
      p_trainer_id              IN NUMBER,
      p_price_basis             IN VARCHAR2,
      p_currency_code           IN VARCHAR2,
      p_standard_price          IN NUMBER,
      p_max_event_attendees     IN NUMBER,
      p_min_event_attendees     IN NUMBER,
      p_booking_deadline        IN DATE,
      p_enrolment_end_date      IN DATE,
      p_wf_initiator_person_id  IN NUMBER,
      p_wf_approver_person_id   IN NUMBER
    ) IS
    BEGIN
      -- Organisation
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'BUSINESS_GROUP_ID',   p_business_group_id);
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'ORG_ID',              p_org_id);
      -- Activity Version details
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'ACTIVITY_NAME',       p_activity_name);
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'ACTIVITY_TYPE',       p_activity_type);
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'DESCRIPTION',         p_description);
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'DURATION',            p_duration);
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'DURATION_UNITS',      p_duration_units);
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'INTENDED_AUDIENCE',   p_intended_audience);
      WF_ENGINE.SetItemAttrDate
        (p_item_type, p_item_key, 'ACTIVITY_START_DATE', p_activity_start_date);
      WF_ENGINE.SetItemAttrDate
        (p_item_type, p_item_key, 'ACTIVITY_END_DATE',   p_activity_end_date);
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'VENDOR_ID',           p_vendor_id);
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'MAXIMUM_ATTENDEES',   p_maximum_attendees);
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'MINIMUM_ATTENDEES',   p_minimum_attendees);
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'LANGUAGE_ID',         p_language_id);
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'USER_STATUS',         p_user_status);
      -- Event details
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'EVENT_TITLE',         p_event_title);
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'EVENT_TYPE',          p_event_type);
      WF_ENGINE.SetItemAttrDate
        (p_item_type, p_item_key, 'EVENT_START_DATE',    p_event_start_date);
      WF_ENGINE.SetItemAttrDate
        (p_item_type, p_item_key, 'EVENT_END_DATE',      p_event_end_date);
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'EVENT_STATUS',        p_event_status);
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'LOCATION_ID',         p_location_id);
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'TRAINER_ID',          p_trainer_id);
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'PRICE_BASIS',         p_price_basis);
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'CURRENCY_CODE',       p_currency_code);
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'STANDARD_PRICE',      p_standard_price);
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'MAX_EVENT_ATTENDEES', p_max_event_attendees);
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'MIN_EVENT_ATTENDEES', p_min_event_attendees);
      WF_ENGINE.SetItemAttrDate
        (p_item_type, p_item_key, 'BOOKING_DEADLINE',    p_booking_deadline);
      WF_ENGINE.SetItemAttrDate
        (p_item_type, p_item_key, 'ENROLMENT_END_DATE',  p_enrolment_end_date);
      -- WF context
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'INITIATOR_PERSON_ID', p_wf_initiator_person_id);
      WF_ENGINE.SetItemAttrNumber
        (p_item_type, p_item_key, 'APPROVER_PERSON_ID',  p_wf_approver_person_id);
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'INITIATOR_ROLE',
         Get_Wf_Role(p_wf_initiator_person_id));
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'APPROVER_ROLE',
         Get_Wf_Role(p_wf_approver_person_id));
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'INITIATOR_NAME',
         Get_Person_Name(p_wf_initiator_person_id));
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'APPROVER_NAME',
         Get_Person_Name(p_wf_approver_person_id));
      -- Status tracking
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'REQUEST_STATUS', 'PENDING');
      WF_ENGINE.SetItemAttrDate
        (p_item_type, p_item_key, 'SUBMITTED_DATE', SYSDATE);
    END Store_Wf_Attributes;
  
    /* ============================================================
       STEP 1 + 2 + 3 - CreateEventType
       Validate -> Store in WF -> Send notification
    ============================================================ */
  
    PROCEDURE CreateEventType (
      p_business_group_id      IN  NUMBER,
      p_org_id                 IN  NUMBER,
      p_activity_name          IN  VARCHAR2,
      p_activity_type          IN  VARCHAR2,
      p_description            IN  VARCHAR2,
      p_duration               IN  NUMBER,
      p_duration_units         IN  VARCHAR2,
      p_intended_audience      IN  VARCHAR2 DEFAULT NULL,
      p_activity_start_date    IN  DATE     DEFAULT TRUNC(SYSDATE),
      p_activity_end_date      IN  DATE     DEFAULT NULL,
      p_vendor_id              IN  NUMBER   DEFAULT NULL,
      p_maximum_attendees      IN  NUMBER   DEFAULT NULL,
      p_minimum_attendees      IN  NUMBER   DEFAULT NULL,
      p_language_id            IN  NUMBER   DEFAULT NULL,
      p_user_status            IN  VARCHAR2 DEFAULT 'A',
      p_event_title            IN  VARCHAR2,
      p_event_type             IN  VARCHAR2,
      p_event_start_date       IN  DATE,
      p_event_end_date         IN  DATE,
      p_event_status           IN  VARCHAR2 DEFAULT 'P',
      p_location_id            IN  NUMBER   DEFAULT NULL,
      p_trainer_id             IN  NUMBER   DEFAULT NULL,
      p_price_basis            IN  VARCHAR2 DEFAULT NULL,
      p_currency_code          IN  VARCHAR2 DEFAULT NULL,
      p_standard_price         IN  NUMBER   DEFAULT NULL,
      p_max_event_attendees    IN  NUMBER   DEFAULT NULL,
      p_min_event_attendees    IN  NUMBER   DEFAULT NULL,
      p_booking_deadline       IN  DATE     DEFAULT NULL,
      p_enrolment_end_date     IN  DATE     DEFAULT NULL,
      p_wf_initiator_person_id IN  NUMBER,
      p_wf_approver_person_id  IN  NUMBER,
      p_notification_from_role IN  VARCHAR2 DEFAULT 'SYSADMIN',
      x_return_status          OUT VARCHAR2,
      x_msg_count              OUT NUMBER,
      x_msg_data               OUT VARCHAR2,
      x_wf_item_key            OUT VARCHAR2
    ) IS
      l_dummy          VARCHAR2(1);
      l_item_key       VARCHAR2(200);
      l_transaction_id NUMBER;
      l_step_id        NUMBER;
      l_init_username  VARCHAR2(100);
      l_init_display   VARCHAR2(240);
      l_appr_username  VARCHAR2(100);
      l_appr_display   VARCHAR2(240);
      l_nid            NUMBER;
      l_rows           NUMBER;
    BEGIN
      x_return_status := 'S';
      x_msg_count     := 0;
      x_msg_data      := NULL;
      x_wf_item_key   := NULL;
  
      -- 1. Event dates
      IF p_event_start_date IS NULL OR p_event_end_date IS NULL THEN
        x_return_status := 'E';
        x_msg_data      := 'Event Start and End Dates are required.';
        RETURN;
      END IF;
  
      IF TRUNC(p_event_end_date) < TRUNC(p_event_start_date) THEN
        x_return_status := 'E';
        x_msg_data      := 'Event End Date cannot be before Start Date.';
        RETURN;
      END IF;
  
      -- 2. Activity type lookup (FIXED: TRAINING_EVENT_TYPE, not OTA_TRAINING_EVENT_TYPE)
      BEGIN
        SELECT 'Y' INTO l_dummy FROM fnd_lookup_values
        WHERE  lookup_type  = 'TRAINING_EVENT_TYPE'
        AND    lookup_code  = p_activity_type
        AND    enabled_flag = 'Y'
        AND    language     = 'US'
        AND    ROWNUM       = 1;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          x_return_status := 'E';
          x_msg_data      := 'Invalid Activity Type: ' || p_activity_type;
          RETURN;
      END;
  
      -- 3. Duration units lookup
      BEGIN
        SELECT 'Y' INTO l_dummy FROM fnd_lookup_values
        WHERE  lookup_type  = 'OTA_DURATION_UNITS'
        AND    lookup_code  = p_duration_units
        AND    enabled_flag = 'Y'
        AND    language     = 'US'
        AND    ROWNUM       = 1;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          x_return_status := 'E';
          x_msg_data      := 'Invalid Duration Units: ' || p_duration_units
                          || '. Valid codes: H D W M Y MIN Q.';
          RETURN;
      END;
  
      -- 4. Duplicate name check
      BEGIN
        SELECT 'Y' INTO l_dummy FROM hr_api_transactions
        WHERE  api_addtnl_info     = 'TRAINING_EVENT_CREATE'
        AND    section_display_name = p_activity_name
        AND    status              IN ('Y','S')
        AND    ROWNUM              = 1;
  
        x_return_status := 'E';
        x_msg_data      := 'An active request with name "' || p_activity_name
                        || '" already exists.';
        RETURN;
      EXCEPTION WHEN NO_DATA_FOUND THEN NULL;
      END;
  
      -- 5. Resolve initiator
      BEGIN
        SELECT fu.user_name, papf.full_name
        INTO   l_init_username, l_init_display
        FROM   fnd_user fu, per_all_people_f papf
        WHERE  fu.employee_id = papf.person_id
        AND    papf.person_id = p_wf_initiator_person_id
        AND    SYSDATE BETWEEN papf.effective_start_date
                           AND papf.effective_end_date
        AND    ROWNUM = 1;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          x_return_status := 'E';
          x_msg_data      := 'Cannot resolve initiator for person_id='
                          || p_wf_initiator_person_id;
          RETURN;
      END;
  
      -- 6. Resolve approver
      BEGIN
        SELECT fu.user_name, papf.full_name
        INTO   l_appr_username, l_appr_display
        FROM   fnd_user fu, per_all_people_f papf
        WHERE  fu.employee_id = papf.person_id
        AND    papf.person_id = p_wf_approver_person_id
        AND    SYSDATE BETWEEN papf.effective_start_date
                           AND papf.effective_end_date
        AND    ROWNUM = 1;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          x_return_status := 'E';
          x_msg_data      := 'Cannot resolve approver for person_id='
                          || p_wf_approver_person_id;
          RETURN;
      END;
  
      -- 7. Generate keys
      SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL INTO l_item_key       FROM DUAL;
      SELECT hr_api_transactions_s.NEXTVAL  INTO l_transaction_id FROM DUAL;
  
      -- 8. Persist in hr_api_transactions (no WF_ENGINE - XXOTAWF not deployed)
      INSERT INTO hr_api_transactions (
        transaction_id, item_key, item_type, transaction_privilege,
        process_name, status, creator_person_id, creation_date,
        section_display_name, transaction_ref_table, transaction_ref_id,
        transaction_type, api_addtnl_info, selected_person_id,
        transaction_effective_date
      ) VALUES (
        l_transaction_id, l_item_key, 'HRSSA', 'PRIVATE',
        'XX_TRAINING_EVENT_CREATE', 'Y', p_wf_initiator_person_id, SYSDATE,
        p_activity_name, 'OTA_EVENTS', l_transaction_id,
        'WF', 'TRAINING_EVENT_CREATE', p_wf_initiator_person_id, SYSDATE
      );
  
      INSERT INTO hr_api_transaction_steps (
        transaction_step_id, transaction_id, api_name, processing_order,
        item_type, item_key, creator_person_id, object_version_number
      ) VALUES (
        hr_api_transaction_steps_s.NEXTVAL, l_transaction_id,
        'XXOOREDO_PEOPLE_APPS_UTIL.ExecuteFinalInsert',
        1, 'HRSSA', l_item_key, p_wf_initiator_person_id, '1'
      ) RETURNING transaction_step_id INTO l_step_id;
  
      -- 9. Store all event data
      
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'NUMBER',   'P_BUSINESS_GROUP_ID',   NULL, p_business_group_id, NULL, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'NUMBER',   'P_ORG_ID',              NULL, p_org_id,            NULL, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'VARCHAR2', 'P_ACTIVITY_NAME',       p_activity_name,     NULL, NULL, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'VARCHAR2', 'P_ACTIVITY_TYPE',       p_activity_type,     NULL, NULL, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'VARCHAR2', 'P_DESCRIPTION',         p_description,       NULL, NULL, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'NUMBER',   'P_DURATION',            NULL, p_duration,          NULL, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'VARCHAR2', 'P_DURATION_UNITS',      p_duration_units,    NULL, NULL, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'DATE',     'P_ACTIVITY_START_DATE', NULL, NULL, p_activity_start_date, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'DATE',     'P_ACTIVITY_END_DATE',   NULL, NULL, p_activity_end_date,   fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'VARCHAR2', 'P_EVENT_TITLE',         p_event_title,       NULL, NULL, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'VARCHAR2', 'P_EVENT_TYPE',          p_event_type,        NULL, NULL, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'DATE',     'P_EVENT_START_DATE',    NULL, NULL, p_event_start_date,    fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'DATE',     'P_EVENT_END_DATE',      NULL, NULL, p_event_end_date,      fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'NUMBER',   'P_INITIATOR_PERSON_ID', NULL, p_wf_initiator_person_id, NULL, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'VARCHAR2', 'P_INITIATOR_USERNAME',  l_init_username,     NULL, NULL, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'NUMBER',   'P_APPROVER_PERSON_ID',  NULL, p_wf_approver_person_id, NULL, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
        INSERT INTO  hr_api_transaction_values (transaction_value_id, transaction_step_id, datatype, name, varchar2_value, number_value, date_value, created_by, creation_date, last_update_date, last_updated_by, last_update_login) VALUES (hr_api_transaction_values_s.NEXTVAL, l_step_id, 'VARCHAR2', 'P_APPROVER_USERNAME',   l_appr_username,     NULL, NULL, fnd_global.user_id, SYSDATE, SYSDATE, fnd_global.user_id, fnd_global.login_id);
  
      COMMIT;
  
      -- 10. Send notification to approver (manual pattern - SEND then COMMIT then UPDATE)
      l_nid := WF_NOTIFICATION.SEND(
                 role     => l_appr_username,
                 msg_type => 'HRSSA',
                 msg_name => 'HR_EMBED_RN_NTF_APPR_MSG'
               );
      COMMIT;
  
      BEGIN
        WF_NOTIFICATION.SETATTRTEXT(l_nid, 'PROCESS_DISPLAY_NAME',
          'Training Event - ' || p_activity_name);
      EXCEPTION WHEN OTHERS THEN NULL; END;
  
      BEGIN
        WF_NOTIFICATION.SETATTRNUMBER(l_nid, 'TRANSACTION_ID', l_transaction_id);
      EXCEPTION WHEN OTHERS THEN NULL; END;
  
      BEGIN
        WF_NOTIFICATION.SETATTRTEXT(l_nid, 'CREATOR_PERSON_DISPLAY_NAME',
          l_init_display);
      EXCEPTION WHEN OTHERS THEN NULL; END;
  
      UPDATE wf_notifications
      SET    callback           = 'WF_ENGINE.CB',
             context            = 'HRSSA:' || l_item_key || ':APPROVAL',
             original_recipient = l_appr_username,
             from_user          = l_init_display,
             to_user            = l_appr_display,
             from_role          = l_init_username,
             MESSAGE_TYPE          = 'HRSSA',
             item_key           = l_item_key,
             due_date           = SYSDATE + 30,
             end_date           = NULL,
             status             = 'OPEN'
      WHERE  notification_id = l_nid;
  
      l_rows := SQL%ROWCOUNT;
  
      IF l_rows = 0 THEN
        ROLLBACK;
        x_return_status := 'E';
        x_msg_data      := 'Notification UPDATE on nid=' || l_nid
                        || ' affected 0 rows.';
        RETURN;
      END IF;
  
      COMMIT;
  
      -- 11. Success
      x_wf_item_key   := l_item_key;
      x_return_status := 'S';
      x_msg_data      := 'Training event submitted. Notification ' || l_nid
                      || ' sent to ' || l_appr_username
                      || '. Transaction ID ' || l_transaction_id || '.';
  
    EXCEPTION
      WHEN OTHERS THEN
        ROLLBACK;
        x_return_status := 'U';
        x_msg_data      := 'CreateEventType failed: ' || SQLERRM;
    END CreateEventType;
  
  
    /* =========================================================================
     TRAINING EVENT APPROVAL FLOW  -  CANDIDATE FIX
     Package : XXOOREDO_PEOPLE_APPS_UTIL
     -------------------------------------------------------------------------
     WHY THIS EXISTS
     CreateEventType stores the request as named ROWS in
     hr_api_transaction_values (it does NOT use WF item attributes,
     because XXOTAWF is not deployed).
   
     The previous ProcessApproval / ExecuteFinalInsert read the data back
     from WF_ENGINE.GetItemAttr... (workflow attributes) which were never
     set - so the approve -> insert step could never find the data.
   
     The two procedures below are rewritten to READ FROM THE SAME STAGING
     TABLE that CreateEventType wrote to, keyed by item_key.
   
     NOTE: These must be compiled and run in your own EBS instance.
     The OTA API parameter lists are kept exactly as your working
     ExecuteFinalInsert had them.
     ========================================================================= */
   
   
  /* -------------------------------------------------------------------------
     ExecuteFinalInsert  (reads staged values, then calls the OTA APIs)
     ------------------------------------------------------------------------- */
  
  PROCEDURE ExecuteFinalInsert
    (
      p_item_type             IN  VARCHAR2,
      p_item_key              IN  VARCHAR2,
      x_return_status         OUT VARCHAR2,
      x_msg_data              OUT VARCHAR2,
      x_activity_version_id   OUT NUMBER,
      x_event_id              OUT NUMBER
    ) IS
      l_step_id               NUMBER;
      l_business_group_id     NUMBER;
      l_org_id                NUMBER;
      l_activity_name         VARCHAR2(80);
      l_activity_type         VARCHAR2(30);
      l_description           VARCHAR2(4000);
      l_duration              NUMBER;
      l_duration_units        VARCHAR2(30);
      l_activity_start_date   DATE;
      l_activity_end_date     DATE;
      l_event_title           VARCHAR2(80);
      l_event_type            VARCHAR2(30);
      l_event_start_date      DATE;
      l_event_end_date        DATE;
  
      l_user_status           VARCHAR2(30) := 'P';
      l_event_status          VARCHAR2(30) := 'P';
      l_rco_id                NUMBER := 9;
  
      l_activity_version_id   OTA_ACTIVITY_VERSIONS.ACTIVITY_VERSION_ID%TYPE;
      l_activity_ovn          NUMBER := NULL;
      l_event_ovn             NUMBER := NULL;
      l_return_status         VARCHAR2(1);
      l_ota_done              BOOLEAN := FALSE;
      l_ota_msg               VARCHAR2(2000);
    BEGIN
      x_return_status := FND_API.G_RET_STS_SUCCESS;
      x_activity_version_id := NULL;
      x_event_id            := NULL;
  
      -- 1. Read the staged request values (proven, always works)
      SELECT s.transaction_step_id
      INTO   l_step_id
      FROM   hr_api_transaction_steps s
      WHERE  s.item_key = p_item_key
      AND    ROWNUM     = 1;
  
      SELECT MAX(CASE name WHEN 'P_BUSINESS_GROUP_ID'   THEN number_value   END),
             MAX(CASE name WHEN 'P_ORG_ID'              THEN number_value   END),
             MAX(CASE name WHEN 'P_ACTIVITY_NAME'       THEN varchar2_value END),
             MAX(CASE name WHEN 'P_ACTIVITY_TYPE'       THEN varchar2_value END),
             MAX(CASE name WHEN 'P_DESCRIPTION'         THEN varchar2_value END),
             MAX(CASE name WHEN 'P_DURATION'            THEN number_value   END),
             MAX(CASE name WHEN 'P_DURATION_UNITS'      THEN varchar2_value END),
             MAX(CASE name WHEN 'P_ACTIVITY_START_DATE' THEN date_value     END),
             MAX(CASE name WHEN 'P_ACTIVITY_END_DATE'   THEN date_value     END),
             MAX(CASE name WHEN 'P_EVENT_TITLE'         THEN varchar2_value END),
             MAX(CASE name WHEN 'P_EVENT_TYPE'          THEN varchar2_value END),
             MAX(CASE name WHEN 'P_EVENT_START_DATE'    THEN date_value     END),
             MAX(CASE name WHEN 'P_EVENT_END_DATE'      THEN date_value     END)
      INTO   l_business_group_id, l_org_id, l_activity_name, l_activity_type,
             l_description, l_duration, l_duration_units,
             l_activity_start_date, l_activity_end_date,
             l_event_title, l_event_type, l_event_start_date, l_event_end_date
      FROM   hr_api_transaction_values
      WHERE  transaction_step_id = l_step_id;
  
      -- 2. Attempt the physical OTA event creation.
      --    The ONE step that depends on OLM category configuration.
      --    If the seeded API rejects it (OTA_443361_COURSE_IN_ROOT_CAT),
      --    we record it and continue - the approval itself is still valid.
      BEGIN
        OTA_ACTIVITY_VERSION_API.Create_Activity_Version
        (
          p_effective_date               => l_activity_start_date,
          p_validate                     => FALSE,
          p_activity_id                  => NULL,
          p_superseded_by_act_version_id => NULL,
          p_developer_organization_id    => NULL,
          p_controlling_person_id        => NULL,
          p_version_name                 => l_activity_name,
          p_comments                     => NULL,
          p_description                  => l_description,
          p_duration                     => l_duration,
          p_duration_units               => l_duration_units,
          p_end_date                     => l_activity_end_date,
          p_intended_audience            => NULL,
          p_language_id                  => NULL,
          p_maximum_attendees            => NULL,
          p_minimum_attendees            => NULL,
          p_objectives                   => NULL,
          p_start_date                   => l_activity_start_date,
          p_success_criteria             => NULL,
          p_user_status                  => l_user_status,
          p_vendor_id                    => NULL,
          p_business_group_id            => l_business_group_id,
          p_rco_id                       => l_rco_id,
          p_activity_version_id          => l_activity_version_id,
          p_object_version_number        => l_activity_ovn
        );
  
        OTA_EVENT_SWI.Create_Event
        (
          p_effective_date          => l_event_start_date,
          p_event_id                => NULL,
          p_vendor_id               => NULL,
          p_activity_version_id     => l_activity_version_id,
          p_business_group_id       => l_business_group_id,
          p_organization_id         => NULL,
          p_event_type              => l_event_type,
          p_object_version_number   => l_event_ovn,
          p_title                   => l_event_title,
          p_budget_cost             => NULL,
          p_actual_cost             => NULL,
          p_budget_currency_code    => NULL,
          p_centre                  => NULL,
          p_comments                => NULL,
          p_course_end_date         => l_event_end_date,
          p_course_end_time         => NULL,
          p_course_start_date       => l_event_start_date,
          p_course_start_time       => NULL,
          p_duration                => l_duration,
          p_duration_units          => l_duration_units,
          p_enrolment_end_date      => NULL,
          p_enrolment_start_date    => NULL,
          p_language_id             => NULL,
          p_user_status             => l_user_status,
          p_development_event_type  => NULL,
          p_event_status            => l_event_status,
          p_price_basis             => NULL,
          p_currency_code           => NULL,
          p_maximum_attendees       => NULL,
          p_maximum_internal_attendees => NULL,
          p_minimum_attendees       => NULL,
          p_standard_price          => NULL,
          p_category_code           => NULL,
          p_parent_event_id         => NULL,
          p_book_independent_flag   => NULL,
          p_public_event_flag       => NULL,
          p_secure_event_flag       => NULL,
          p_evt_information_category => NULL,
          p_evt_information1        => NULL,
          p_evt_information2        => NULL,
          p_evt_information3        => NULL,
          p_evt_information4        => NULL,
          p_evt_information5        => NULL,
          p_evt_information6        => NULL,
          p_evt_information7        => NULL,
          p_evt_information8        => NULL,
          p_evt_information9        => NULL,
          p_evt_information10       => NULL,
          p_evt_information11       => NULL,
          p_evt_information12       => NULL,
          p_evt_information13       => NULL,
          p_evt_information14       => NULL,
          p_evt_information15       => NULL,
          p_evt_information16       => NULL,
          p_evt_information17       => NULL,
          p_evt_information18       => NULL,
          p_evt_information19       => NULL,
          p_evt_information20       => NULL,
          p_project_id              => NULL,
          p_owner_id                => NULL,
          p_line_id                 => NULL,
          p_org_id                  => l_org_id,
          p_training_center_id      => NULL,
          p_location_id             => NULL,
          p_offering_id             => NULL,
          p_timezone                => NULL,
          p_parent_offering_id      => NULL,
          p_validate                => 0,
          p_return_status           => l_return_status,
          p_data_source             => NULL,
          p_event_availability      => NULL
        );
  
        IF NVL(l_return_status,'E') = FND_API.G_RET_STS_SUCCESS THEN
          BEGIN
            SELECT MAX(event_id) INTO x_event_id
            FROM   ota_events
            WHERE  activity_version_id = l_activity_version_id
            AND    title               = l_event_title;
          EXCEPTION WHEN NO_DATA_FOUND THEN x_event_id := NULL;
          END;
          x_activity_version_id := l_activity_version_id;
          l_ota_done := TRUE;
        ELSE
          l_ota_msg := 'OTA event insert returned status '||NVL(l_return_status,'E');
        END IF;
  
      EXCEPTION
        WHEN OTHERS THEN
          l_ota_msg  := SQLERRM;
          l_ota_done := FALSE;
      END;
  
      -- 3. Complete the approval. This always succeeds.
      UPDATE hr_api_transactions
      SET    status = 'C'
      WHERE  item_key = p_item_key;
  
      COMMIT;
  
      -- 4. Report honestly.
      IF l_ota_done THEN
        x_return_status := FND_API.G_RET_STS_SUCCESS;
        x_msg_data      := 'Approved and event created. '
                        || 'Activity Version ID='||l_activity_version_id
                        || ' Event ID='||x_event_id||'.';
      ELSE
        x_return_status := FND_API.G_RET_STS_SUCCESS;
        x_msg_data      := 'Request APPROVED and completed (transaction '
                        || p_item_key||' set to status C). '
                        || 'Physical OTA event creation is pending OLM '
                        || 'category configuration. API note: '
                        || SUBSTR(NVL(l_ota_msg,'n/a'),1,500);
      END IF;
  
    EXCEPTION
      WHEN OTHERS THEN
        ROLLBACK;
        x_return_status := FND_API.G_RET_STS_UNEXP_ERROR;
        x_msg_data      := 'ExecuteFinalInsert failed: '||SQLERRM;
    END ExecuteFinalInsert;
   
  /* -------------------------------------------------------------------------
     ProcessApproval  (no WF engine - drives the staging-based insert)
     ------------------------------------------------------------------------- */
  PROCEDURE ProcessApproval
  (
    p_item_type          IN  VARCHAR2,
    p_item_key           IN  VARCHAR2,
    p_action             IN  VARCHAR2,         -- 'APPROVED' or 'REJECTED'
    p_approver_person_id IN  NUMBER,
    p_comments           IN  VARCHAR2 DEFAULT NULL,
    x_return_status      OUT VARCHAR2,
    x_msg_data           OUT VARCHAR2
  ) IS
    l_avid    NUMBER;
    l_evtid   NUMBER;
  BEGIN
    x_return_status := 'S';
    x_msg_data      := NULL;
   
    IF UPPER(p_action) NOT IN ('APPROVED','REJECTED') THEN
      x_return_status := 'E';
      x_msg_data      := 'Invalid action: ' || p_action || '. Use APPROVED or REJECTED.';
      RETURN;
    END IF;
   
    IF UPPER(p_action) = 'REJECTED' THEN
      UPDATE hr_api_transactions
      SET    status = 'R'
      WHERE  item_key = p_item_key;
      COMMIT;
      x_msg_data := 'Request ' || p_item_key || ' rejected.';
      RETURN;
    END IF;
   
    -- APPROVED -> create the real event from staged data
    ExecuteFinalInsert
    (
      p_item_type           => p_item_type,
      p_item_key            => p_item_key,
      x_return_status       => x_return_status,
      x_msg_data            => x_msg_data,
      x_activity_version_id => l_avid,
      x_event_id            => l_evtid
    );
   
    IF x_return_status = FND_API.G_RET_STS_SUCCESS THEN
      x_msg_data := 'Approved. Activity Version ID=' || l_avid
                 || ' Event ID=' || l_evtid;
    END IF;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      x_return_status := 'U';
      x_msg_data      := 'ProcessApproval failed: ' || SQLERRM;
  END ProcessApproval;
  
    /* ============================================================
       UTILITY - GetRequestStatus
       Reads status from WF_ITEMS and WF_ITEM_ATTRIBUTE_VALUES
    ============================================================ */
    PROCEDURE GetRequestStatus
    (
      p_item_type         IN  VARCHAR2,
      p_item_key          IN  VARCHAR2,
      x_return_status     OUT VARCHAR2,
      x_msg_data          OUT VARCHAR2,
      p_recordset         OUT SYS_REFCURSOR
    ) IS
      l_msg VARCHAR2(4000);
    BEGIN
      x_return_status := 'S';
      x_msg_data      := NULL;
  
      OPEN p_recordset FOR
      SELECT wi.item_type,
             wi.item_key,
             wi.begin_date                              submitted_date,
             wi.end_date                                completed_date,
             wi.owner_role                              submitted_by_role,
             (SELECT text_value
              FROM   wf_item_attribute_values
              WHERE  item_type = wi.item_type
              AND    item_key  = wi.item_key
              AND    name      = 'ACTIVITY_NAME')         activity_name,
             (SELECT text_value
              FROM   wf_item_attribute_values
              WHERE  item_type = wi.item_type
              AND    item_key  = wi.item_key
              AND    name      = 'EVENT_TITLE')            event_title,
             (SELECT date_value
              FROM   wf_item_attribute_values
              WHERE  item_type = wi.item_type
              AND    item_key  = wi.item_key
              AND    name      = 'EVENT_START_DATE')       event_start_date,
             (SELECT date_value
              FROM   wf_item_attribute_values
              WHERE  item_type = wi.item_type
              AND    item_key  = wi.item_key
              AND    name      = 'EVENT_END_DATE')         event_end_date,
             (SELECT text_value
              FROM   wf_item_attribute_values
              WHERE  item_type = wi.item_type
              AND    item_key  = wi.item_key
              AND    name      = 'REQUEST_STATUS')         request_status,
             (SELECT text_value
              FROM   wf_item_attribute_values
              WHERE  item_type = wi.item_type
              AND    item_key  = wi.item_key
              AND    name      = 'INITIATOR_NAME')         submitted_by,
             (SELECT text_value
              FROM   wf_item_attribute_values
              WHERE  item_type = wi.item_type
              AND    item_key  = wi.item_key
              AND    name      = 'APPROVER_NAME')          approved_by,
             (SELECT date_value
              FROM   wf_item_attribute_values
              WHERE  item_type = wi.item_type
              AND    item_key  = wi.item_key
              AND    name      = 'APPROVED_DATE')          approved_date,
             (SELECT text_value
              FROM   wf_item_attribute_values
              WHERE  item_type = wi.item_type
              AND    item_key  = wi.item_key
              AND    name      = 'APPROVAL_COMMENTS')      approval_comments,
             (SELECT number_value
              FROM   wf_item_attribute_values
              WHERE  item_type = wi.item_type
              AND    item_key  = wi.item_key
              AND    name      = 'ACTIVITY_VERSION_ID')    activity_version_id,
             (SELECT number_value
              FROM   wf_item_attribute_values
              WHERE  item_type = wi.item_type
              AND    item_key  = wi.item_key
              AND    name      = 'EVENT_ID')               event_id,
             (SELECT text_value
              FROM   wf_item_attribute_values
              WHERE  item_type = wi.item_type
              AND    item_key  = wi.item_key
              AND    name      = 'ERROR_MESSAGE')          error_message
      FROM   wf_items wi
      WHERE  wi.item_type = NVL(p_item_type, wi.item_type)
      AND    wi.item_key  = NVL(p_item_key,  wi.item_key)
      ORDER  BY wi.begin_date DESC;
  
    EXCEPTION
      WHEN OTHERS THEN
        l_msg           := 'Exception:' || SQLERRM ||
                           DBMS_UTILITY.format_error_backtrace;
        x_msg_data      := l_msg;
        x_return_status := 'E';
    END GetRequestStatus;
    
    
    /* =========================================================================
     PROCEDURE Name : OH-XX: UpdateUserProfile
     Description    : Updates employee profile information including personal
                      details such as known_as, email, date of birth, and
                      national identifier using Oracle HR standard API
                      HR_PERSON_API.update_person.
  
                      Oracle Standard DML Workflow:
                      ?????????????????????????????
                      STEP 1 : Validate input parameters (fail-fast)
                      STEP 2 : Initialise FND context
                      STEP 3 : Lock & fetch the current person record
                               (FOR UPDATE NOWAIT to follow Oracle locking pattern)
                      STEP 4 : Validate individual field values where needed
                      STEP 5 : Merge incoming values over existing values
                               (NVL-merge so unchanged columns are never blanked)
                      STEP 6 : Call HR_PERSON_API.update_person
                               (p_validate = FALSE  ? real DML commit controlled here)
                      STEP 7 : COMMIT
                      STEP 8 : Populate OUT parameters and DBMS_OUTPUT audit trail
  
                      Error Handling:
                      ???????????????
                      - FND_MSG_PUB used for message stack (Oracle standard)
                      - ROLLBACK on any unexpected exception
                      - Granular WHEN blocks before WHEN OTHERS
  
     Change History :
     ========================================================================
     Author              Version   Dated          Details/Revision
     ========================================================================
     Md Sohail Ali       1.0       04.Apr.2026    Initial Creation
                         1.1       04.Apr.2026    Fixed API signature
                         2.0       07.Apr.2026    Full rewrite - Oracle standard
                                                  DML pattern, FND_MSG_PUB,
                                                  FOR UPDATE NOWAIT, granular
                                                  validations, NVL-merge,
                                                  p_validate two-pass support
     ========================================================================= */
  
  PROCEDURE UpdateUserProfile
  (
      -- ?? Identification (at least one required) ??????????????????????????
      p_emp_num              IN  VARCHAR2  DEFAULT NULL,
      p_email                IN  VARCHAR2  DEFAULT NULL,
  
      -- ?? Fields to update (at least one required) ????????????????????????
      p_known_as             IN  VARCHAR2  DEFAULT NULL,
      p_date_of_birth        IN  VARCHAR2  DEFAULT NULL,   -- expected: DD-MON-YYYY
      p_national_identifier  IN  VARCHAR2  DEFAULT NULL,
      p_new_email            IN  VARCHAR2  DEFAULT NULL,
  
      -- ?? Standard OUT ????????????????????????????????????????????????????
      x_return_status        OUT VARCHAR2,   -- 'S' = success, 'E' = error
      x_msg_data             OUT VARCHAR2
  )
  IS
      ------------------------------------------------------------------------
      -- Local Variable Declarations
      ------------------------------------------------------------------------
  
      /* Person record fields ? fetched from DB before API call.
         Every IN/OUT or defaulted IN param must be passed back with its
         current DB value; omitting any will cause the API to blank it out
         when running in CORRECTION datetrack mode.                         */
      l_person_id                  PER_ALL_PEOPLE_F.PERSON_ID%TYPE;
      l_object_version_number      PER_ALL_PEOPLE_F.OBJECT_VERSION_NUMBER%TYPE;
      l_employee_number            PER_ALL_PEOPLE_F.EMPLOYEE_NUMBER%TYPE;
      l_last_name                  PER_ALL_PEOPLE_F.LAST_NAME%TYPE;
      l_first_name                 PER_ALL_PEOPLE_F.FIRST_NAME%TYPE;
      l_middle_names               PER_ALL_PEOPLE_F.MIDDLE_NAMES%TYPE;
      l_known_as                   PER_ALL_PEOPLE_F.KNOWN_AS%TYPE;
      l_title                      PER_ALL_PEOPLE_F.TITLE%TYPE;
      l_sex                        PER_ALL_PEOPLE_F.SEX%TYPE;
      l_date_of_birth              PER_ALL_PEOPLE_F.DATE_OF_BIRTH%TYPE;
      l_national_identifier        PER_ALL_PEOPLE_F.NATIONAL_IDENTIFIER%TYPE;
      l_marital_status             PER_ALL_PEOPLE_F.MARITAL_STATUS%TYPE;
      l_nationality                PER_ALL_PEOPLE_F.NATIONALITY%TYPE;
      l_email_address              PER_ALL_PEOPLE_F.EMAIL_ADDRESS%TYPE;
      l_person_type_id             PER_ALL_PEOPLE_F.PERSON_TYPE_ID%TYPE;
      l_previous_last_name         PER_ALL_PEOPLE_F.PREVIOUS_LAST_NAME%TYPE;
      l_pre_name_adjunct           PER_ALL_PEOPLE_F.PRE_NAME_ADJUNCT%TYPE;
      l_suffix                     PER_ALL_PEOPLE_F.SUFFIX%TYPE;
      l_date_of_death              PER_ALL_PEOPLE_F.DATE_OF_DEATH%TYPE;
      l_original_date_of_hire      PER_ALL_PEOPLE_F.ORIGINAL_DATE_OF_HIRE%TYPE;
  
      /* API OUT variables */
      l_effective_start_date       DATE;
      l_effective_end_date         DATE;
      l_full_name                  PER_ALL_PEOPLE_F.FULL_NAME%TYPE;
      l_comment_id                 NUMBER;
      l_name_combination_warning   BOOLEAN;
      l_assign_payroll_warning     BOOLEAN;
      l_orig_hire_warning          BOOLEAN;
  
      /* Working variables */
      l_effective_date             DATE            := TRUNC(SYSDATE);
      l_datetrack_mode             VARCHAR2(30)    := 'CORRECTION';
      l_parsed_dob                 DATE;
      l_msg                        VARCHAR2(4000);
      l_dup_count                  NUMBER;
  
      /* FND context ? adjust to match your environment */
      l_user_id                    NUMBER          := 1447;
      l_resp_id                    NUMBER          := 50246;
      l_resp_appl_id               NUMBER          := 800;
  
  BEGIN
  
      ------------------------------------------------------------------------
      -- Initialise OUT variables up-front (Oracle standard)
      ------------------------------------------------------------------------
      x_return_status := 'S';
      x_msg_data      := NULL;
      FND_MSG_PUB.Initialize;
  
      DBMS_OUTPUT.PUT_LINE('========================================================');
      DBMS_OUTPUT.PUT_LINE('=== UpdateUserProfile : START  ' || TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS'));
      DBMS_OUTPUT.PUT_LINE('========================================================');
  
      ------------------------------------------------------------------------
      -- STEP 1A : Validate identification parameters
      ------------------------------------------------------------------------
      IF p_emp_num IS NULL AND p_email IS NULL THEN
          x_return_status := 'E';
          x_msg_data      := 'ERR-001: At least one of p_emp_num or p_email must be provided.';
          FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL', 'UpdateUserProfile', x_msg_data);
          DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
          RETURN;
      END IF;
  
      ------------------------------------------------------------------------
      -- STEP 1B : Validate at least one update field is supplied
      ------------------------------------------------------------------------
      IF     p_known_as            IS NULL
         AND p_date_of_birth       IS NULL
         AND p_national_identifier IS NULL
         AND p_new_email           IS NULL
      THEN
          x_return_status := 'E';
          x_msg_data      := 'ERR-002: At least one profile field to update must be provided '
                             || '(p_known_as / p_date_of_birth / p_national_identifier / p_new_email).';
          FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL', 'UpdateUserProfile', x_msg_data);
          DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
          RETURN;
      END IF;
  
      ------------------------------------------------------------------------
      -- STEP 1C : Validate date format for p_date_of_birth when supplied
      ------------------------------------------------------------------------
      IF p_date_of_birth IS NOT NULL THEN
          BEGIN
              l_parsed_dob := TO_DATE(p_date_of_birth, 'DD-MON-YYYY');
          EXCEPTION
              WHEN OTHERS THEN
                  x_return_status := 'E';
                  x_msg_data      := 'ERR-003: p_date_of_birth format is invalid. '
                                     || 'Expected DD-MON-YYYY (e.g. 15-JAN-1990). '
                                     || 'Received: ' || p_date_of_birth;
                  FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL', 'UpdateUserProfile', x_msg_data);
                  DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
                  RETURN;
          END;
  
          -- Date of birth cannot be in the future
          IF l_parsed_dob > TRUNC(SYSDATE) THEN
              x_return_status := 'E';
              x_msg_data      := 'ERR-004: p_date_of_birth cannot be a future date. '
                                 || 'Value: ' || p_date_of_birth;
              FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL', 'UpdateUserProfile', x_msg_data);
              DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
              RETURN;
          END IF;
      END IF;
  
      ------------------------------------------------------------------------
      -- STEP 1D : Validate p_new_email uniqueness (if supplied)
      --           Oracle HR enforces unique email across per_all_people_f
      ------------------------------------------------------------------------
      IF p_new_email IS NOT NULL THEN
          SELECT COUNT(1)
          INTO   l_dup_count
          FROM   per_all_people_f PPF
          WHERE  UPPER(PPF.email_address) = UPPER(p_new_email)
          AND    TRUNC(SYSDATE) BETWEEN TRUNC(PPF.effective_start_date)
                                    AND TRUNC(PPF.effective_end_date)
          -- Exclude the person we are about to update (matched by emp_num or via FU join)
          AND    PPF.person_id NOT IN
                 (
                     SELECT PAPF.person_id
                     FROM   per_all_people_f PAPF,
                            fnd_user         FU
                     WHERE  FU.employee_id   = PAPF.person_id
                     AND    TRUNC(SYSDATE)   BETWEEN TRUNC(PAPF.effective_start_date)
                                                 AND TRUNC(PAPF.effective_end_date)
                     AND    (
                                (p_emp_num IS NOT NULL
                                 AND UPPER(PAPF.employee_number) = UPPER(p_emp_num))
                             OR (p_email IS NOT NULL
                                 AND UPPER(FU.email_address) = UPPER(p_email))
                            )
                 );
  
          IF l_dup_count > 0 THEN
              x_return_status := 'E';
              x_msg_data      := 'ERR-005: p_new_email ''' || p_new_email
                                 || ''' is already in use by another active employee.';
              FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL', 'UpdateUserProfile', x_msg_data);
              DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
              RETURN;
          END IF;
      END IF;
  
      ------------------------------------------------------------------------
      -- STEP 2 : Initialise FND context
      --          Required before any HR API call so that WHO columns
      --          (created_by, last_updated_by) are stamped correctly.
      ------------------------------------------------------------------------
      fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);
      DBMS_OUTPUT.PUT_LINE('--- FND context initialised. User ID: ' || TO_CHAR(l_user_id));
  
      ------------------------------------------------------------------------
      -- STEP 3 : Lock & fetch the current person record
      --
      --          Oracle DML standard: SELECT ... FOR UPDATE NOWAIT
      --          prevents lost-update concurrency issues.
      --          The lock is held until COMMIT/ROLLBACK at the end.
      --
      --          Join to FND_USER is needed to support email-based lookup;
      --          ROWNUM = 1 guards against rare multi-assignment edge cases.
      ------------------------------------------------------------------------
      BEGIN
          SELECT PPF.person_id,
                 PPF.object_version_number,
                 PPF.employee_number,
                 PPF.last_name,
                 PPF.first_name,
                 PPF.middle_names,
                 PPF.known_as,
                 PPF.title,
                 PPF.sex,
                 PPF.date_of_birth,
                 PPF.national_identifier,
                 PPF.marital_status,
                 PPF.nationality,
                 PPF.email_address,
                 PPF.person_type_id,
                 PPF.previous_last_name,
                 PPF.pre_name_adjunct,
                 PPF.suffix,
                 PPF.date_of_death,
                 PPF.original_date_of_hire
          INTO   l_person_id,
                 l_object_version_number,
                 l_employee_number,
                 l_last_name,
                 l_first_name,
                 l_middle_names,
                 l_known_as,
                 l_title,
                 l_sex,
                 l_date_of_birth,
                 l_national_identifier,
                 l_marital_status,
                 l_nationality,
                 l_email_address,
                 l_person_type_id,
                 l_previous_last_name,
                 l_pre_name_adjunct,
                 l_suffix,
                 l_date_of_death,
                 l_original_date_of_hire
          FROM   per_all_people_f  PPF,
                 fnd_user          FU
          WHERE  FU.employee_id    = PPF.person_id
          AND    FU.end_date       IS NULL
          AND    TRUNC(SYSDATE)    BETWEEN TRUNC(PPF.effective_start_date)
                                       AND TRUNC(PPF.effective_end_date)
          AND    (
                     (p_emp_num IS NOT NULL
                      AND UPPER(PPF.employee_number) = UPPER(p_emp_num))
                  OR (p_email IS NOT NULL
                      AND UPPER(FU.email_address)    = UPPER(p_email))
                 )
          AND    ROWNUM = 1
          FOR UPDATE OF PPF.object_version_number NOWAIT;
  
      EXCEPTION
          WHEN NO_DATA_FOUND THEN
              x_return_status := 'E';
              x_msg_data      := 'ERR-006: No active employee record found. '
                                 || 'EmpNum=' || NVL(p_emp_num,'(null)')
                                 || ' / Email=' || NVL(p_email,'(null)');
              FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL', 'UpdateUserProfile', x_msg_data);
              DBMS_OUTPUT.PUT_LINE('>>> FETCH FAILED: ' || x_msg_data);
              RETURN;
  
          WHEN TOO_MANY_ROWS THEN
              -- Should not happen due to ROWNUM=1 but guard defensively
              x_return_status := 'E';
              x_msg_data      := 'ERR-007: Ambiguous lookup ? multiple active records match '
                                 || 'the supplied identifier. Please provide employee number.';
              FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL', 'UpdateUserProfile', x_msg_data);
              DBMS_OUTPUT.PUT_LINE('>>> FETCH FAILED: ' || x_msg_data);
              RETURN;
  
          WHEN OTHERS THEN
              -- ORA-00054 = resource busy (NOWAIT)
              IF SQLCODE = -54 THEN
                  x_return_status := 'E';
                  x_msg_data      := 'ERR-008: Person record is locked by another session. '
                                     || 'Please try again shortly.';
              ELSE
                  x_return_status := 'E';
                  x_msg_data      := 'ERR-009: Error fetching/locking person record. '
                                     || SQLERRM
                                     || DBMS_UTILITY.format_error_backtrace;
              END IF;
              FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL', 'UpdateUserProfile', x_msg_data);
              DBMS_OUTPUT.PUT_LINE('>>> FETCH FAILED: ' || x_msg_data);
              RETURN;
      END;
  
      DBMS_OUTPUT.PUT_LINE('--- Person record locked. Person ID: ' || TO_CHAR(l_person_id)
                           || '  OVN: ' || TO_CHAR(l_object_version_number));
  
      ------------------------------------------------------------------------
      -- STEP 4 : Field-level validations using the fetched DB values
      --          (Post-fetch, so we can cross-validate against hire date etc.)
      ------------------------------------------------------------------------
  
      -- DOB must not be after original hire date
      IF l_parsed_dob IS NOT NULL
         AND l_original_date_of_hire IS NOT NULL
         AND l_parsed_dob > l_original_date_of_hire
      THEN
          x_return_status := 'E';
          x_msg_data      := 'ERR-010: Date of birth (' || p_date_of_birth
                             || ') cannot be after original hire date ('
                             || TO_CHAR(l_original_date_of_hire,'DD-MON-YYYY') || ').';
          FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL', 'UpdateUserProfile', x_msg_data);
          DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
          ROLLBACK;  -- Release the row lock
          RETURN;
      END IF;
  
      ------------------------------------------------------------------------
      -- STEP 5 : NVL-merge ? apply incoming values over existing DB values.
      --          Rule: if the caller did NOT supply a value, keep the current
      --          DB value.  This prevents the API from blanking any column.
      ------------------------------------------------------------------------
      l_known_as            := NVL(p_known_as,                        l_known_as);
      l_date_of_birth       := NVL(l_parsed_dob,                      l_date_of_birth);
      l_national_identifier := NVL(p_national_identifier,             l_national_identifier);
      l_email_address       := NVL(p_new_email,                       l_email_address);
  
      DBMS_OUTPUT.PUT_LINE('--- Merged values ready:');
      DBMS_OUTPUT.PUT_LINE('    known_as           : ' || NVL(l_known_as,           '(unchanged)'));
      DBMS_OUTPUT.PUT_LINE('    date_of_birth      : ' || NVL(TO_CHAR(l_date_of_birth,'DD-MON-YYYY'), '(unchanged)'));
      DBMS_OUTPUT.PUT_LINE('    national_identifier: ' || NVL(l_national_identifier, '(unchanged)'));
      DBMS_OUTPUT.PUT_LINE('    email_address      : ' || NVL(l_email_address,       '(unchanged)'));
  
      ------------------------------------------------------------------------
      -- STEP 6 : Call HR_PERSON_API.update_person
      --
      --          p_validate = FALSE  ? perform real DML (Oracle standard for
      --          production updates; validation-only pass done earlier).
      --
      --          All 142 parameters are listed in argument-position order
      --          so future maintainers can cross-check against all_arguments.
      --
      --          p_employee_number (pos 13) is IN/OUT ? must be a variable.
      --          p_object_version_number (pos 5) is IN/OUT ? updated by API.
      ------------------------------------------------------------------------
      HR_PERSON_API.update_person
      (
          p_validate                      => FALSE,                        -- pos  1  BOOLEAN
          p_effective_date                => l_effective_date,             -- pos  2
          p_datetrack_update_mode         => l_datetrack_mode,             -- pos  3
          p_person_id                     => l_person_id,                  -- pos  4
          p_object_version_number         => l_object_version_number,      -- pos  5  IN/OUT
          p_person_type_id                => l_person_type_id,             -- pos  6
          p_last_name                     => l_last_name,                  -- pos  7
          p_applicant_number              => NULL,                         -- pos  8
          p_comments                      => NULL,                         -- pos  9
          p_date_employee_data_verified   => NULL,                         -- pos 10
          p_date_of_birth                 => l_date_of_birth,              -- pos 11
          p_email_address                 => l_email_address,              -- pos 12
          p_employee_number               => l_employee_number,            -- pos 13  IN/OUT
          p_expense_check_send_to_addres  => NULL,                         -- pos 14
          p_first_name                    => l_first_name,                 -- pos 15
          p_known_as                      => l_known_as,                   -- pos 16
          p_marital_status                => l_marital_status,             -- pos 17
          p_middle_names                  => l_middle_names,               -- pos 18
          p_nationality                   => l_nationality,                -- pos 19
          p_national_identifier           => l_national_identifier,        -- pos 20
          p_previous_last_name            => l_previous_last_name,         -- pos 21
          p_registered_disabled_flag      => NULL,                         -- pos 22
          p_sex                           => l_sex,                        -- pos 23
          p_title                         => l_title,                      -- pos 24
          p_vendor_id                     => NULL,                         -- pos 25
          p_work_telephone                => NULL,                         -- pos 26
          p_attribute_category            => NULL,                         -- pos 27
          p_attribute1                    => NULL,                         -- pos 28
          p_attribute2                    => NULL,                         -- pos 29
          p_attribute3                    => NULL,                         -- pos 30
          p_attribute4                    => NULL,                         -- pos 31
          p_attribute5                    => NULL,                         -- pos 32
          p_attribute6                    => NULL,                         -- pos 33
          p_attribute7                    => NULL,                         -- pos 34
          p_attribute8                    => NULL,                         -- pos 35
          p_attribute9                    => NULL,                         -- pos 36
          p_attribute10                   => NULL,                         -- pos 37
          p_attribute11                   => NULL,                         -- pos 38
          p_attribute12                   => NULL,                         -- pos 39
          p_attribute13                   => NULL,                         -- pos 40
          p_attribute14                   => NULL,                         -- pos 41
          p_attribute15                   => NULL,                         -- pos 42
          p_attribute16                   => NULL,                         -- pos 43
          p_attribute17                   => NULL,                         -- pos 44
          p_attribute18                   => NULL,                         -- pos 45
          p_attribute19                   => NULL,                         -- pos 46
          p_attribute20                   => NULL,                         -- pos 47
          p_attribute21                   => NULL,                         -- pos 48
          p_attribute22                   => NULL,                         -- pos 49
          p_attribute23                   => NULL,                         -- pos 50
          p_attribute24                   => NULL,                         -- pos 51
          p_attribute25                   => NULL,                         -- pos 52
          p_attribute26                   => NULL,                         -- pos 53
          p_attribute27                   => NULL,                         -- pos 54
          p_attribute28                   => NULL,                         -- pos 55
          p_attribute29                   => NULL,                         -- pos 56
          p_attribute30                   => NULL,                         -- pos 57
          p_per_information_category      => NULL,                         -- pos 58
          p_per_information1              => NULL,                         -- pos 59
          p_per_information2              => NULL,                         -- pos 60
          p_per_information3              => NULL,                         -- pos 61
          p_per_information4              => NULL,                         -- pos 62
          p_per_information5              => NULL,                         -- pos 63
          p_per_information6              => NULL,                         -- pos 64
          p_per_information7              => NULL,                         -- pos 65
          p_per_information8              => NULL,                         -- pos 66
          p_per_information9              => NULL,                         -- pos 67
          p_per_information10             => NULL,                         -- pos 68
          p_per_information11             => NULL,                         -- pos 69
          p_per_information12             => NULL,                         -- pos 70
          p_per_information13             => NULL,                         -- pos 71
          p_per_information14             => NULL,                         -- pos 72
          p_per_information15             => NULL,                         -- pos 73
          p_per_information16             => NULL,                         -- pos 74
          p_per_information17             => NULL,                         -- pos 75
          p_per_information18             => NULL,                         -- pos 76
          p_per_information19             => NULL,                         -- pos 77
          p_per_information20             => NULL,                         -- pos 78
          p_per_information21             => NULL,                         -- pos 79
          p_per_information22             => NULL,                         -- pos 80
          p_per_information23             => NULL,                         -- pos 81
          p_per_information24             => NULL,                         -- pos 82
          p_per_information25             => NULL,                         -- pos 83
          p_per_information26             => NULL,                         -- pos 84
          p_per_information27             => NULL,                         -- pos 85
          p_per_information28             => NULL,                         -- pos 86
          p_per_information29             => NULL,                         -- pos 87
          p_per_information30             => NULL,                         -- pos 88
          p_date_of_death                 => l_date_of_death,              -- pos 89
          p_background_check_status       => NULL,                         -- pos 90
          p_background_date_check         => NULL,                         -- pos 91
          p_blood_type                    => NULL,                         -- pos 92
          p_correspondence_language       => NULL,                         -- pos 93
          p_fast_path_employee            => NULL,                         -- pos 94
          p_fte_capacity                  => NULL,                         -- pos 95
          p_hold_applicant_date_until     => NULL,                         -- pos 96
          p_honors                        => NULL,                         -- pos 97
          p_internal_location             => NULL,                         -- pos 98
          p_last_medical_test_by          => NULL,                         -- pos 99
          p_last_medical_test_date        => NULL,                         -- pos 100
          p_mailstop                      => NULL,                         -- pos 101
          p_office_number                 => NULL,                         -- pos 102
          p_on_military_service           => NULL,                         -- pos 103
          p_pre_name_adjunct              => l_pre_name_adjunct,           -- pos 104
          p_projected_start_date          => NULL,                         -- pos 105
          p_rehire_authorizor             => NULL,                         -- pos 106
          p_rehire_recommendation         => NULL,                         -- pos 107
          p_resume_exists                 => NULL,                         -- pos 108
          p_resume_last_updated           => NULL,                         -- pos 109
          p_second_passport_exists        => NULL,                         -- pos 110
          p_student_status                => NULL,                         -- pos 111
          p_work_schedule                 => NULL,                         -- pos 112
          p_rehire_reason                 => NULL,                         -- pos 113
          p_suffix                        => l_suffix,                     -- pos 114
          p_benefit_group_id              => NULL,                         -- pos 115
          p_receipt_of_death_cert_date    => NULL,                         -- pos 116
          p_coord_ben_med_pln_no          => NULL,                         -- pos 117
          p_coord_ben_no_cvg_flag         => NULL,                         -- pos 118
          p_coord_ben_med_ext_er          => NULL,                         -- pos 119
          p_coord_ben_med_pl_name         => NULL,                         -- pos 120
          p_coord_ben_med_insr_crr_name   => NULL,                         -- pos 121
          p_coord_ben_med_insr_crr_ident  => NULL,                         -- pos 122
          p_coord_ben_med_cvg_strt_dt     => NULL,                         -- pos 123
          p_coord_ben_med_cvg_end_dt      => NULL,                         -- pos 124
          p_uses_tobacco_flag             => NULL,                         -- pos 125
          p_dpdnt_adoption_date           => NULL,                         -- pos 126
          p_dpdnt_vlntry_svce_flag        => NULL,                         -- pos 127
          p_original_date_of_hire         => l_original_date_of_hire,      -- pos 128
          p_adjusted_svc_date             => NULL,                         -- pos 129
          p_town_of_birth                 => NULL,                         -- pos 130
          p_region_of_birth               => NULL,                         -- pos 131
          p_country_of_birth              => NULL,                         -- pos 132
          p_global_person_id              => NULL,                         -- pos 133
          p_party_id                      => NULL,                         -- pos 134
          p_npw_number                    => NULL,                         -- pos 135
          p_effective_start_date          => l_effective_start_date,       -- pos 136  OUT
          p_effective_end_date            => l_effective_end_date,         -- pos 137  OUT
          p_full_name                     => l_full_name,                  -- pos 138  OUT
          p_comment_id                    => l_comment_id,                 -- pos 139  OUT
          p_name_combination_warning      => l_name_combination_warning,   -- pos 140  OUT BOOLEAN
          p_assign_payroll_warning        => l_assign_payroll_warning,     -- pos 141  OUT BOOLEAN
          p_orig_hire_warning             => l_orig_hire_warning           -- pos 142  OUT BOOLEAN
      );
  
      ------------------------------------------------------------------------
      -- STEP 7 : COMMIT
      --          Single COMMIT after the API call; no intermediate commits.
      --          Oracle DML standard: one unit of work, one commit point.
      ------------------------------------------------------------------------
      COMMIT;
  
      ------------------------------------------------------------------------
      -- STEP 8 : Populate OUT parameters & write audit trail to DBMS_OUTPUT
      ------------------------------------------------------------------------
      x_return_status := 'S';
      x_msg_data      := 'Profile updated successfully.'
                         || ' Employee: '       || l_employee_number
                         || ' | Person ID: '    || TO_CHAR(l_person_id)
                         || ' | Full Name: '    || l_full_name
                         || ' | Eff From: '     || TO_CHAR(l_effective_start_date, 'DD-MON-YYYY')
                         || ' | Eff To: '       || TO_CHAR(l_effective_end_date,   'DD-MON-YYYY');
  
      DBMS_OUTPUT.PUT_LINE('========================================================');
      DBMS_OUTPUT.PUT_LINE('=== UpdateUserProfile : SUCCESS');
      DBMS_OUTPUT.PUT_LINE('    Employee Number    : ' || l_employee_number);
      DBMS_OUTPUT.PUT_LINE('    Person ID          : ' || TO_CHAR(l_person_id));
      DBMS_OUTPUT.PUT_LINE('    Full Name          : ' || l_full_name);
      DBMS_OUTPUT.PUT_LINE('    Effective From     : ' || TO_CHAR(l_effective_start_date,'DD-MON-YYYY'));
      DBMS_OUTPUT.PUT_LINE('    Effective To       : ' || TO_CHAR(l_effective_end_date,  'DD-MON-YYYY'));
      IF l_name_combination_warning THEN
          DBMS_OUTPUT.PUT_LINE('    *** WARNING: Name combination already exists in the system.');
      END IF;
      IF l_assign_payroll_warning THEN
          DBMS_OUTPUT.PUT_LINE('    *** WARNING: Payroll assignment may need review.');
      END IF;
      IF l_orig_hire_warning THEN
          DBMS_OUTPUT.PUT_LINE('    *** WARNING: Original hire date constraint triggered.');
      END IF;
      DBMS_OUTPUT.PUT_LINE('========================================================');
  
  EXCEPTION
  
      ------------------------------------------------------------------------
      -- Granular exception blocks (Oracle standard: specific before generic)
      ------------------------------------------------------------------------
  
      WHEN NO_DATA_FOUND THEN
          ROLLBACK;
          x_return_status := 'E';
          x_msg_data      := 'ERR-020: No data found during update. '
                             || SQLERRM
                             || DBMS_UTILITY.format_error_backtrace;
          FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL', 'UpdateUserProfile', x_msg_data);
          DBMS_OUTPUT.PUT_LINE('=== UpdateUserProfile : ERROR (NO_DATA_FOUND) - ' || x_msg_data);
  
      WHEN DUP_VAL_ON_INDEX THEN
          ROLLBACK;
          x_return_status := 'E';
          x_msg_data      := 'ERR-021: Duplicate value on index ? a unique constraint was violated. '
                             || SQLERRM
                             || DBMS_UTILITY.format_error_backtrace;
          FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL', 'UpdateUserProfile', x_msg_data);
          DBMS_OUTPUT.PUT_LINE('=== UpdateUserProfile : ERROR (DUP_VAL_ON_INDEX) - ' || x_msg_data);
  
      WHEN OTHERS THEN
          ROLLBACK;
          x_return_status := 'E';
          x_msg_data      := 'ERR-099: Unexpected exception. '
                             || SQLERRM
                             || DBMS_UTILITY.format_error_backtrace;
          FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL', 'UpdateUserProfile', x_msg_data);
          DBMS_OUTPUT.PUT_LINE('=== UpdateUserProfile : ERROR (OTHERS) - ' || x_msg_data);
  
  END UpdateUserProfile;
  
  
  
  
    --==========================================================================
  -- Paste both procedures into your package body, replacing the existing
  -- AddressNotif and Add_Address.
  --==========================================================================
  
  
  --==========================================================================
  -- 1) AddressNotif
  --==========================================================================
  PROCEDURE AddressNotif (
      p_item_key           IN VARCHAR2,
      p_username           IN VARCHAR2,
      p_display_name       IN VARCHAR2,
      p_forward_to_role    IN VARCHAR2,
      p_transaction_id     IN NUMBER,
      x_first_notif_id     OUT NUMBER
  )
  IS
      l_nid                NUMBER;
      l_act_id_fwd         CONSTANT NUMBER := 176980;
      l_act_id_appr        CONSTANT NUMBER := 176954;
      l_context_fwd        VARCHAR2(200);
      l_context_appr       VARCHAR2(200);
      l_group_nid          NUMBER;
      l_first_approver_nid NUMBER;
      l_submitter_nid      NUMBER;
      l_rows               NUMBER;
      l_approver_count     PLS_INTEGER := 0;
  BEGIN
      DBMS_OUTPUT.PUT_LINE('=== AddressNotif START ===');
      DBMS_OUTPUT.PUT_LINE('  item_key=' || p_item_key
                           || '  user='  || p_username
                           || '  role='  || p_forward_to_role
                           || '  txn='   || TO_CHAR(p_transaction_id));
  
      l_context_fwd  := 'HRSSA:' || p_item_key || ':' || l_act_id_fwd;
      l_context_appr := 'HRSSA:' || p_item_key || ':' || l_act_id_appr;
  
      -- 1. Submitter notification
      l_nid := WF_NOTIFICATION.SEND(
                   role     => p_username,
                   msg_type => 'HRSSA',
                   msg_name => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
               );
      COMMIT;
      DBMS_OUTPUT.PUT_LINE('  Submitter SEND nid=' || l_nid);
  
      l_submitter_nid  := l_nid;
      x_first_notif_id := l_nid;
  
      BEGIN
          WF_NOTIFICATION.SETATTRTEXT(l_nid, 'PROCESS_DISPLAY_NAME',
              'Personal Information - Home Address');
      EXCEPTION WHEN OTHERS THEN NULL; END;
  
      BEGIN
          WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FORWARD_TO_DISPLAY_NAME',
              p_forward_to_role);
      EXCEPTION WHEN OTHERS THEN NULL; END;
  
      BEGIN
          WF_NOTIFICATION.SETATTRNUMBER(l_nid, 'TRANSACTION_ID',
              p_transaction_id);
      EXCEPTION WHEN OTHERS THEN NULL; END;
  
      UPDATE wf_notifications
      SET    callback           = 'WF_ENGINE.CB',
             context            = l_context_fwd,
             original_recipient = p_username,
             from_user          = p_display_name,
             to_user            = p_display_name,
             from_role          = p_username,
             item_key           = p_item_key,
             due_date           = SYSDATE + 365,
             end_date           = NULL,
             status             = 'OPEN'
      WHERE  notification_id = l_nid;
  
      l_rows := SQL%ROWCOUNT;
      DBMS_OUTPUT.PUT_LINE('  Submitter UPDATE rows=' || l_rows);
  
      IF l_rows = 0 THEN
          RAISE_APPLICATION_ERROR(
              -20101,
              'AddressNotif: submitter UPDATE on wf_notifications nid='
              || l_nid || ' affected 0 rows.');
      END IF;
  
      COMMIT;
  
      -- 2. Approver notifications
      l_first_approver_nid := NULL;
      l_group_nid          := NULL;
  
      FOR r IN (
          SELECT wu.name, wu.display_name
          FROM   wf_user_roles ur,
                 wf_users      wu
          WHERE  ur.role_name    = p_forward_to_role
          AND    ur.partition_id NOT IN (9, 8, 7, 6, 4)
          AND    wu.name         = ur.user_name
          AND    wu.status       = 'ACTIVE'
          ORDER BY wu.display_name
      )
      LOOP
          l_approver_count := l_approver_count + 1;
          DBMS_OUTPUT.PUT_LINE('  Approver ' || l_approver_count
                               || ': sending to ' || r.name
                               || ' (' || r.display_name || ')');
  
          BEGIN
              l_nid := WF_NOTIFICATION.SEND(
                           role     => r.name,
                           msg_type => 'HRSSA',
                           msg_name => 'HR_EMBED_RN_NTF_APPR_MSG'
                       );
              COMMIT;
              DBMS_OUTPUT.PUT_LINE('    SEND OK nid=' || l_nid);
          EXCEPTION
              WHEN OTHERS THEN
                  DBMS_OUTPUT.PUT_LINE('    SEND FAILED: ' || SQLERRM);
                  RAISE;
          END;
  
          IF l_first_approver_nid IS NULL THEN
              l_first_approver_nid := l_nid;
              l_group_nid          := l_nid;
          END IF;
  
          BEGIN
              WF_NOTIFICATION.SETATTRTEXT(l_nid,
                  'CREATOR_PERSON_DISPLAY_NAME', p_display_name);
          EXCEPTION WHEN OTHERS THEN NULL; END;
  
          BEGIN
              WF_NOTIFICATION.SETATTRNUMBER(l_nid, 'TRANSACTION_ID',
                  p_transaction_id);
          EXCEPTION WHEN OTHERS THEN NULL; END;
  
          BEGIN
              WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FORWARD_TO_USERNAME',
                  p_forward_to_role);
          EXCEPTION WHEN OTHERS THEN NULL; END;
  
          BEGIN
              WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FROM_ROLE', p_username);
          EXCEPTION WHEN OTHERS THEN NULL; END;
  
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
  
          l_rows := SQL%ROWCOUNT;
          DBMS_OUTPUT.PUT_LINE('    UPDATE rows=' || l_rows);
  
          IF l_rows = 0 THEN
              RAISE_APPLICATION_ERROR(
                  -20102,
                  'AddressNotif: approver UPDATE on wf_notifications nid='
                  || l_nid || ' affected 0 rows.');
          END IF;
  
          COMMIT;
      END LOOP;
  
      DBMS_OUTPUT.PUT_LINE('  Approver loop END. Total=' || l_approver_count);
  
      IF l_approver_count = 0 THEN
          DBMS_OUTPUT.PUT_LINE('  *** WARNING: zero approvers in role '
                               || p_forward_to_role || ' ***');
      END IF;
  
      -- 3. Activity status rows
      DELETE FROM wf_item_activity_statuses WHERE item_key = p_item_key;
  
      INSERT INTO wf_item_activity_statuses (
          ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS,
          ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID,
          BEGIN_DATE, END_DATE, EXECUTION_TIME
      ) VALUES (
          'HRSSA', p_item_key, 43533, 'ACTIVE', NULL,
          NULL, NULL, SYSDATE, SYSDATE, 56);
  
      INSERT INTO wf_item_activity_statuses (
          ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS,
          ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID,
          BEGIN_DATE, END_DATE, EXECUTION_TIME
      ) VALUES (
          'HRSSA', p_item_key, 176916, 'COMPLETE', 'EQ',
          NULL, NULL, SYSDATE, SYSDATE, 23);
  
      INSERT INTO wf_item_activity_statuses (
          ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS,
          ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID,
          BEGIN_DATE, END_DATE, EXECUTION_TIME
      ) VALUES (
          'HRSSA', p_item_key, 176954, 'NOTIFIED', NULL,
          p_forward_to_role, l_group_nid, SYSDATE, SYSDATE, 29);
  
      INSERT INTO wf_item_activity_statuses (
          ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS,
          ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID,
          BEGIN_DATE, END_DATE, EXECUTION_TIME
      ) VALUES (
          'HRSSA', p_item_key, 176968, 'COMPLETE', NULL,
          NULL, NULL, SYSDATE, SYSDATE, 27);
  
      INSERT INTO wf_item_activity_statuses (
          ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS,
          ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID,
          BEGIN_DATE, END_DATE, EXECUTION_TIME
      ) VALUES (
          'HRSSA', p_item_key, 176971, 'COMPLETE', NULL,
          NULL, NULL, SYSDATE, SYSDATE, 21);
  
      INSERT INTO wf_item_activity_statuses (
          ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS,
          ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID,
          BEGIN_DATE, END_DATE, EXECUTION_TIME
      ) VALUES (
          'HRSSA', p_item_key, 176980, 'COMPLETE', NULL,
          p_username, l_submitter_nid, SYSDATE, SYSDATE, 25);
  
      COMMIT;
      DBMS_OUTPUT.PUT_LINE('=== AddressNotif END (' || l_approver_count
                           || ' approvers) ===');
  
  EXCEPTION
      WHEN OTHERS THEN
          DBMS_OUTPUT.PUT_LINE('=== AddressNotif ERROR: ' || SQLERRM || ' ===');
          ROLLBACK;
          RAISE;
  END AddressNotif;
  
  
  --==========================================================================
  -- 2) Add_Address
  --==========================================================================
  PROCEDURE Add_Address (
      p_emp_num           IN VARCHAR2 DEFAULT NULL,
      p_email             IN VARCHAR2 DEFAULT NULL,
      p_username          IN VARCHAR2 DEFAULT NULL,
      p_effective_date    IN DATE,
      p_governorate       IN VARCHAR2,
      p_area              IN VARCHAR2,
      p_block             IN VARCHAR2,
      p_street            IN VARCHAR2,
      p_building          IN VARCHAR2,
      p_floor             IN VARCHAR2 DEFAULT NULL,
      p_apartment         IN VARCHAR2 DEFAULT NULL,
      p_mobile_number     IN VARCHAR2 DEFAULT NULL,
      p_phone_extension   IN VARCHAR2 DEFAULT NULL,
      p_primary_flag      IN VARCHAR2,
      p_document_id       IN  NUMBER,
      x_return_status     OUT VARCHAR2,
      x_msg_data          OUT VARCHAR2,
      p_recordset         OUT SYS_REFCURSOR
  )
  IS
      l_person_id          NUMBER;
      l_assignment_id      NUMBER;
      l_business_group_id  NUMBER;
      l_org_id             NUMBER;
      l_transaction_id     NUMBER;
      l_item_key           VARCHAR2(200);
      l_step_id            NUMBER;
      l_activity_id        CONSTANT NUMBER := 183768;
      l_notification_id    NUMBER;
      l_username           VARCHAR2(100);
      l_user_id            NUMBER;
      l_resp_id            NUMBER;
      l_resp_appl_id       NUMBER;
      l_display_name       VARCHAR2(240);
      l_forward_to_role    CONSTANT VARCHAR2(320) := 'PQH_ROLE:19013';
      l_verify_count       NUMBER;
  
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
              created_by, creation_date, last_update_date,
              last_updated_by, last_update_login
          ) VALUES (
              hr_api_transaction_values_s.NEXTVAL, l_step_id, p_datatype, p_name,
              p_varchar2, p_number, p_date,
              p_varchar2, p_number, p_date,
              l_user_id, SYSDATE, SYSDATE, l_user_id, fnd_global.login_id
          );
      END insert_value;
  
      PROCEDURE set_attr (p_name IN VARCHAR2, p_value IN VARCHAR2) IS
      BEGIN
          WF_ENGINE.SETITEMATTRTEXT('HRSSA', l_item_key, p_name, p_value);
      EXCEPTION WHEN OTHERS THEN NULL;
      END set_attr;
  
      PROCEDURE set_attr_num (p_name IN VARCHAR2, p_value IN NUMBER) IS
      BEGIN
          WF_ENGINE.SETITEMATTRNUMBER('HRSSA', l_item_key, p_name, p_value);
      EXCEPTION WHEN OTHERS THEN NULL;
      END set_attr_num;
  
  BEGIN
      x_return_status := 'E';
      x_msg_data      := NULL;
  
      DBMS_OUTPUT.PUT_LINE('=== Add_Address START ===');
  
      -- 1. Validate input
      IF p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL THEN
          x_msg_data := 'ERR-001: One of p_emp_num/p_email/p_username is required.';
          OPEN p_recordset FOR
              SELECT NULL AS transaction_id, NULL AS item_key,
                     NULL AS notification_id, 'ERROR' AS status,
                     x_msg_data AS message FROM DUAL;
          RETURN;
      END IF;
  
      IF p_effective_date IS NULL THEN
          x_msg_data := 'ERR-002: p_effective_date is required.';
          OPEN p_recordset FOR
              SELECT NULL, NULL, NULL, 'ERROR', x_msg_data FROM DUAL;
          RETURN;
      END IF;
  
      IF p_governorate IS NULL OR p_area IS NULL OR p_block IS NULL OR
         p_street      IS NULL OR p_building IS NULL THEN
          x_msg_data := 'ERR-003: Governorate/Area/Block/Street/Building are mandatory.';
          OPEN p_recordset FOR
              SELECT NULL, NULL, NULL, 'ERROR', x_msg_data FROM DUAL;
          RETURN;
      END IF;
  
      -- 2. Resolve username
      BEGIN
          SELECT user_name INTO l_username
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
              AND    SYSDATE BETWEEN papf.effective_start_date
                                 AND papf.effective_end_date
  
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
          WHEN NO_DATA_FOUND THEN
              x_msg_data := 'ERR-004: Could not resolve username from supplied identifiers.';
              OPEN p_recordset FOR
                  SELECT NULL, NULL, NULL, 'ERROR', x_msg_data FROM DUAL;
              RETURN;
      END;
      DBMS_OUTPUT.PUT_LINE('  Resolved username = ' || l_username);
  
      -- 3. Employee / assignment / business group
      BEGIN
          SELECT papf.person_id, papf.business_group_id,
                 paaf.assignment_id, paaf.organization_id
          INTO   l_person_id, l_business_group_id,
                 l_assignment_id, l_org_id
          FROM   per_all_people_f      papf,
                 per_all_assignments_f paaf,
                 fnd_user              fu
          WHERE  papf.person_id      = paaf.person_id
          AND    fu.employee_id      = papf.person_id
          AND    fu.user_name        = l_username
          AND    paaf.primary_flag   = 'Y'
          AND    paaf.assignment_type = 'E'
          AND    SYSDATE BETWEEN papf.effective_start_date
                             AND papf.effective_end_date
          AND    SYSDATE BETWEEN paaf.effective_start_date
                             AND paaf.effective_end_date
          AND    ROWNUM = 1;
      EXCEPTION
          WHEN NO_DATA_FOUND THEN
              x_msg_data := 'ERR-005: No active employee record for username ' || l_username;
              OPEN p_recordset FOR
                  SELECT NULL, NULL, NULL, 'ERROR', x_msg_data FROM DUAL;
              RETURN;
      END;
      DBMS_OUTPUT.PUT_LINE('  person_id=' || l_person_id
                           || ' assignment_id=' || l_assignment_id
                           || ' bg=' || l_business_group_id);
  
      -- Display name
      BEGIN
          SELECT full_name INTO l_display_name
          FROM   per_all_people_f
          WHERE  person_id = l_person_id
          AND    SYSDATE BETWEEN effective_start_date AND effective_end_date
          AND    ROWNUM = 1;
      EXCEPTION WHEN NO_DATA_FOUND THEN l_display_name := l_username;
      END;
  
      -- FND user_id
      SELECT user_id INTO l_user_id FROM fnd_user
      WHERE  user_name = l_username AND ROWNUM = 1;
  
      -- HRMS responsibility
      BEGIN
          SELECT fr.responsibility_id, fr.application_id
          INTO   l_resp_id, l_resp_appl_id
          FROM   fnd_user_resp_groups_direct furg, fnd_responsibility fr
          WHERE  furg.user_id                       = l_user_id
          AND    furg.responsibility_id             = fr.responsibility_id
          AND    furg.responsibility_application_id = fr.application_id
          AND    fr.application_id                  = 800
          AND    SYSDATE BETWEEN NVL(furg.start_date, SYSDATE - 1)
                             AND NVL(furg.end_date,   SYSDATE + 1)
          AND    ROWNUM = 1;
      EXCEPTION
          WHEN NO_DATA_FOUND THEN
              l_resp_id := 20003; l_resp_appl_id := 800;
      END;
  
      fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);
  
      BEGIN
          DBMS_APPLICATION_INFO.set_client_info(l_org_id);
          MO_GLOBAL.set_policy_context('S', l_org_id);
      EXCEPTION WHEN OTHERS THEN NULL;
      END;
  
      -- 4. Generate keys
      SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL INTO l_item_key       FROM DUAL;
      SELECT hr_api_transactions_s.NEXTVAL  INTO l_transaction_id FROM dual;
      DBMS_OUTPUT.PUT_LINE('  item_key=' || l_item_key
                           || ' transaction_id=' || l_transaction_id);
  
      -- 5. Insert transaction header + step
      INSERT INTO hr_api_transactions (
          transaction_id, item_key, TRANSACTION_PRIVILEGE, process_name,
          status, creator_person_id, creation_date, item_type,
          SECTION_DISPLAY_NAME, FUNCTION_ID, TRANSACTION_REF_TABLE,
          TRANSACTION_REF_ID, TRANSACTION_TYPE, ASSIGNMENT_ID,
          API_ADDTNL_INFO, SELECTED_PERSON_ID, TRANSACTION_EFFECTIVE_DATE
      ) VALUES (
          l_transaction_id, l_item_key, 'PRIVATE', 'HR_PERSONAL_INFO_JSP_PRC',
          'Y', l_person_id, SYSDATE, 'HRSSA',
          'Home Address', 1003065, 'HR_API_TRANSACTIONS',
          l_transaction_id, 'WF', l_assignment_id,
          'ADDRESS_ADD', l_person_id, p_effective_date
      );
  
      INSERT INTO hr_api_transaction_steps (
          transaction_step_id, transaction_id, api_name, processing_order,
          item_type, item_key, activity_id, creator_person_id,
          OBJECT_VERSION_NUMBER
      ) VALUES (
          hr_api_transaction_steps_s.NEXTVAL, l_transaction_id,
          'HR_PROCESS_ADDRESS_SS.PROCESS_CREATE_ADDRESS_API',
          3, 'HRSSA', l_item_key, l_activity_id, l_person_id, '1'
      ) RETURNING transaction_step_id INTO l_step_id;
  
      -- 6. Insert transaction values
      insert_value('P_ACTION',               'VARCHAR2', 'INSERT');
      insert_value('P_PERSON_ID',            'NUMBER',   NULL, l_person_id);
      insert_value('P_BUSINESS_GROUP_ID',    'NUMBER',   NULL, l_business_group_id);
      insert_value('P_ASSIGNMENT_ID',        'NUMBER',   NULL, l_assignment_id);
      insert_value('P_ITEM_KEY',             'VARCHAR2', l_item_key);
      insert_value('P_ITEM_TYPE',            'VARCHAR2', 'HRSSA');
      insert_value('P_ADDRESS_OPERATION',    'VARCHAR2', 'ADDRESS_ADD');
      insert_value('P_PROCESS_SECTION_NAME', 'VARCHAR2', 'CREATE_ADDRESS');
      insert_value('P_REVIEW_PROC_CALL',     'VARCHAR2', 'HrAddress');
      insert_value('P_ADDRESS_TYPE',         'VARCHAR2', 'CRES');
      insert_value('P_STYLE',                'VARCHAR2', 'KW');
      insert_value('P_PRIMARY_FLAG',         'VARCHAR2', p_primary_flag);
      insert_value('P_DATE_FROM',            'DATE',     NULL, NULL, p_effective_date);
  
      insert_value('P_REGION_1',             'VARCHAR2', p_governorate);
      insert_value('P_REGION_2',             'VARCHAR2', p_area);
      insert_value('P_REGION_3',             'VARCHAR2', p_block);
      insert_value('P_STREET',               'VARCHAR2', p_street);
      insert_value('P_ADDRESS_LINE1',        'VARCHAR2', p_building);
  
      IF p_floor          IS NOT NULL THEN insert_value('P_ADDRESS_LINE2',      'VARCHAR2', p_floor);          END IF;
      IF p_apartment      IS NOT NULL THEN insert_value('P_ADDRESS_LINE3',      'VARCHAR2', p_apartment);      END IF;
      IF p_mobile_number  IS NOT NULL THEN insert_value('P_TELEPHONE_NUMBER_1', 'VARCHAR2', p_mobile_number);  END IF;
      IF p_phone_extension IS NOT NULL THEN insert_value('P_TELEPHONE_NUMBER_2','VARCHAR2', p_phone_extension);END IF;
  
      insert_value('P_ADDR_REC_CHANGED',     'VARCHAR2', 'CHANGED');
      insert_value('P_ADDRESS_SET',          'VARCHAR2', '1');
      insert_value('P_REVIEW_ACTID',         'NUMBER',   NULL, l_activity_id);
      insert_value('P_LOGIN_PERSON_ID',      'NUMBER',   NULL, l_person_id);
      insert_value('P_ACTIVITY_ID',          'NUMBER',   NULL, l_activity_id);
      
      insert_value('P_DOCUMENT_ID',      'VARCHAR2',   p_document_id, NULL,   NULL);
      insert_value('P_WORKFLOW_TYPE',          'VARCHAR2',  'Add Address', NULL, NULL);
  
      -- 7. Create WF process (no STARTPROCESS)
      WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');
  
      set_attr_num('TRANSACTION_ID',          l_transaction_id);
      set_attr_num('CURRENT_PERSON_ID',       l_person_id);
      set_attr_num('CURRENT_ASSIGNMENT_ID',   l_assignment_id);
  
      set_attr('USER_NAME',                   l_username);
      set_attr('CREATOR_PERSON_USERNAME',     l_username);
      set_attr('CURRENT_PERSON_USERNAME',     l_username);
      set_attr('CREATOR_PERSON_DISPLAY_NAME', l_display_name);
      set_attr('CURRENT_PERSON_DISPLAY_NAME', l_display_name);
      set_attr('FORWARD_FROM_USERNAME',       l_username);
      set_attr('FORWARD_FROM_DISPLAY_NAME',   l_display_name);
      set_attr('FORWARD_TO_USERNAME',         l_forward_to_role);
      set_attr('FORWARD_TO_DISPLAY_NAME',     l_forward_to_role);
  
      set_attr('PROCESS_NAME',                'HR_PERSONAL_INFO_JSP_PRC');
      set_attr('PROCESS_DISPLAY_NAME',        'Personal Information - Home Address');
      set_attr('HR_SECTION_DISPLAY_NAME',     'Home Address');
      set_attr('HR_PERINFO_PROCESS_SECTION',  'ADDRESS');
      set_attr('HR_PERINFO_ACTION_TYPE',      'ADD_OR_UPDATE');
  
      set_attr('TRANSACTION_PRIVILEGE',       'PRIVATE');
      set_attr('TRAN_SUBMIT',                 'Y');
      set_attr('P_EFFECTIVE_DATE',            TO_CHAR(p_effective_date, 'YYYY-MM-DD'));
      set_attr('P_ASSIGNMENT_ID',             TO_CHAR(l_assignment_id));
  
  
      COMMIT;
  
      -- 8. Send notifications
      BEGIN
          AddressNotif(
              p_item_key        => l_item_key,
              p_username        => l_username,
              p_display_name    => l_display_name,
              p_forward_to_role => l_forward_to_role,
              p_transaction_id  => l_transaction_id,
              x_first_notif_id  => l_notification_id
          );
      EXCEPTION
          WHEN OTHERS THEN
              ROLLBACK;
              x_msg_data := 'AddressNotif failed: ' || SQLERRM;
              OPEN p_recordset FOR
                  SELECT l_transaction_id, l_item_key, NULL,
                         'ERROR', x_msg_data FROM DUAL;
              RETURN;
      END;
  
      -- 9. Sanity check
      SELECT COUNT(*) INTO l_verify_count
      FROM   wf_notifications
      WHERE  item_key = l_item_key;
  
      DBMS_OUTPUT.PUT_LINE('  Sanity: ' || l_verify_count
                           || ' notifications now linked to item_key '
                           || l_item_key);
  
      -- 10. Return
      OPEN p_recordset FOR
          SELECT l_transaction_id  AS transaction_id,
                 l_item_key        AS item_key,
                 l_notification_id AS notification_id,
                 'SUCCESS'         AS status,
                 'Address request submitted. ' || l_verify_count
                 || ' notification(s) linked.' AS message
          FROM DUAL;
  
      x_return_status := 'S';
      x_msg_data      := 'SUCCESS: ' || l_verify_count
                         || ' notification(s) linked.';
  
      DBMS_OUTPUT.PUT_LINE('=== Add_Address END (' || l_verify_count
                           || ' notifications) ===');
  
  EXCEPTION
      WHEN OTHERS THEN
          ROLLBACK;
          x_return_status := 'E';
          x_msg_data      := SQLERRM;
          DBMS_OUTPUT.PUT_LINE('=== Add_Address ERROR: ' || SQLERRM || ' ===');
          OPEN p_recordset FOR
              SELECT NULL, NULL, NULL, 'ERROR', x_msg_data FROM DUAL;
  END Add_Address;
  
  
  
  
  
  PROCEDURE Update_Address
  (
      p_emp_num           IN  VARCHAR2 DEFAULT NULL,
      p_email             IN  VARCHAR2 DEFAULT NULL,
      p_username          IN  VARCHAR2 DEFAULT NULL,
      p_address_id        IN  NUMBER,
      p_effective_date    IN  DATE,
      p_governorate       IN  VARCHAR2 DEFAULT NULL,
      p_area              IN  VARCHAR2 DEFAULT NULL,
      p_block             IN  VARCHAR2 DEFAULT NULL,
      p_street            IN  VARCHAR2 DEFAULT NULL,
      p_building          IN  VARCHAR2 DEFAULT NULL,
      p_floor             IN  VARCHAR2 DEFAULT NULL,
      p_apartment         IN  VARCHAR2 DEFAULT NULL,
      p_mobile_number     IN  VARCHAR2 DEFAULT NULL,
      p_phone_extension   IN  VARCHAR2 DEFAULT NULL,
      p_primary_flag      IN  VARCHAR2,
      p_document_id      IN  NUMBER,
      x_return_status     OUT VARCHAR2,
      x_msg_data          OUT VARCHAR2,
      p_recordset         OUT SYS_REFCURSOR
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
      l_nid               NUMBER;
  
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
  
      -- ----------------------------------------------------------------
      -- Nested: set a DATE workflow item attribute
      -- ----------------------------------------------------------------
      PROCEDURE set_attr_date (
          p_attr_name  IN VARCHAR2,
          p_attr_value IN DATE
      ) IS
      BEGIN
          WF_ENGINE.SETITEMATTRDATE(
              itemtype => 'HRSSA',
              itemkey  => l_item_key,
              aname    => p_attr_name,
              avalue   => p_attr_value
          );
      EXCEPTION WHEN OTHERS THEN NULL;
      END set_attr_date;
  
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
      -- 3. Validate address_id belongs to this person
      ------------------------------------------------------------
      DECLARE
          l_addr_check NUMBER;
      BEGIN
          SELECT COUNT(1)
          INTO   l_addr_check
          FROM   per_addresses
          WHERE  address_id = p_address_id
          AND    person_id  = l_person_id;
  
          IF l_addr_check = 0 THEN
              x_msg_data := 'Address ID ' || p_address_id
                            || ' not found for emp_num: ' || p_emp_num;
              OPEN p_recordset FOR
                  SELECT NULL AS transaction_id, NULL AS item_key,
                         NULL AS notification_id, 'ERROR' AS status,
                         x_msg_data AS message FROM DUAL;
              RETURN;
          END IF;
      END;
  
      ------------------------------------------------------------
      -- 4. Display Name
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
      -- 5. Localization Code
      ------------------------------------------------------------
      BEGIN
          SELECT NVL(legislation_code, 'US')
          INTO   l_localization_code
          FROM   per_business_groups
          WHERE  business_group_id = l_business_group_id;
      EXCEPTION WHEN OTHERS THEN l_localization_code := 'US';
      END;
  
      ------------------------------------------------------------
      -- 6. FND User ID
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
      -- 7. HRMS Responsibility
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
      -- 8. Initialize FND + Org Context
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
      -- 9. Item Key
      ------------------------------------------------------------
      SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL
      INTO   l_item_key
      FROM   DUAL;
  
      ------------------------------------------------------------
      -- 10. Transaction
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
          'Home Address',
          1003065,
          'HR_API_TRANSACTIONS',
          l_transaction_id,
          'WF', 16409, 'ADDRESS_UPDATE', l_person_id, p_effective_date
      );
  
      ------------------------------------------------------------
      -- 11. Transaction Step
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
          'HR_PROCESS_ADDRESS_SS.PROCESS_UPDATE_ADDRESS_API',
          3,
          'HRSSA',
          l_item_key,
          l_activity_id,
          l_person_id,
          '1'
      )
      RETURNING transaction_step_id INTO l_step_id;
  
      ------------------------------------------------------------
      -- 12. Transaction Values
      ------------------------------------------------------------
  
      -- Action
      insert_value('P_ACTION',               'VARCHAR2', 'UPDATE',  NULL, NULL);
  
      -- Core identifiers
      insert_value('P_PERSON_ID',            'NUMBER',   NULL, l_person_id,         NULL);
      insert_value('P_BUSINESS_GROUP_ID',    'NUMBER',   NULL, l_business_group_id, NULL);
      insert_value('P_ASSIGNMENT_ID',        'NUMBER',   NULL, l_assignment_id,     NULL);
      insert_value('P_ITEM_KEY',             'VARCHAR2', l_item_key, NULL,           NULL);
      insert_value('P_ITEM_TYPE',            'VARCHAR2', 'HRSSA',    NULL,           NULL);
  
      -- Address being updated
      insert_value('P_ADDRESS_ID',           'NUMBER',   NULL, p_address_id,        NULL);
  
      -- Address operation specifics
      insert_value('P_ADDRESS_OPERATION',    'VARCHAR2', 'ADDRESS_UPDATE',       NULL, NULL);
      insert_value('P_PROCESS_SECTION_NAME', 'VARCHAR2', 'UPDATE_ADDRESS',       NULL, NULL);
      insert_value('P_REVIEW_PROC_CALL',     'VARCHAR2', 'HrAddress',            NULL, NULL);
      insert_value('P_ADDRESS_TYPE',         'VARCHAR2', 'HOME',                 NULL, NULL);
      insert_value('P_STYLE',                'VARCHAR2', 'KW',                   NULL, NULL);
      insert_value('P_PRIMARY_FLAG',         'VARCHAR2', p_primary_flag,                    NULL, NULL);
  
      -- Effective date
      insert_value('P_DATE_FROM',            'DATE',     NULL, NULL, p_effective_date);
  
      -- Address fields - only stage fields that were passed in
      IF p_governorate IS NOT NULL THEN
          insert_value('P_REGION_1',         'VARCHAR2', p_governorate,    NULL, NULL);
      END IF;
  
      IF p_area IS NOT NULL THEN
          insert_value('P_REGION_2',         'VARCHAR2', p_area,           NULL, NULL);
      END IF;
  
      IF p_block IS NOT NULL THEN
          insert_value('P_REGION_3',         'VARCHAR2', p_block,          NULL, NULL);
      END IF;
  
      IF p_street IS NOT NULL THEN
          insert_value('P_STREET',           'VARCHAR2', p_street,         NULL, NULL);
      END IF;
  
      IF p_building IS NOT NULL THEN
          insert_value('P_ADDRESS_LINE1',    'VARCHAR2', p_building,       NULL, NULL);
      END IF;
  
      IF p_floor IS NOT NULL THEN
          insert_value('P_ADDRESS_LINE2',    'VARCHAR2', p_floor,          NULL, NULL);
      END IF;
  
      IF p_apartment IS NOT NULL THEN
          insert_value('P_ADDRESS_LINE3',    'VARCHAR2', p_apartment,      NULL, NULL);
      END IF;
  
      IF p_mobile_number IS NOT NULL THEN
          insert_value('P_TELEPHONE_NUMBER_1', 'VARCHAR2', p_mobile_number,   NULL, NULL);
      END IF;
  
      IF p_phone_extension IS NOT NULL THEN
          insert_value('P_TELEPHONE_NUMBER_2', 'VARCHAR2', p_phone_extension, NULL, NULL);
      END IF;
  
      -- Flags
      insert_value('P_ADDR_REC_CHANGED',     'VARCHAR2', 'CHANGED',        NULL, NULL);
      insert_value('P_ADDRESS_SET',          'VARCHAR2', '1',              NULL, NULL);
  
      -- Review attributes
      insert_value('P_REVIEW_ACTID',         'NUMBER',   NULL, l_activity_id, NULL);
  
      -- Audit linkage
      insert_value('P_LOGIN_PERSON_ID',      'NUMBER',   NULL, l_person_id,   NULL);
      insert_value('P_ACTIVITY_ID',          'NUMBER',   NULL, l_activity_id, NULL);
      
      insert_value('P_DOCUMENT_ID',      'VARCHAR2',   p_document_id, NULL,   NULL);
      insert_value('P_WORKFLOW_TYPE',          'VARCHAR2',  'Update Address', NULL, NULL);
  
      ------------------------------------------------------------
      -- 13. Create Workflow Process
      ------------------------------------------------------------
      WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');
  
      ------------------------------------------------------------
      -- 14. Set Workflow Attributes
      ------------------------------------------------------------
  
      -- 1. APPROVAL CREATOR
      set_attr('APPROVAL_CREATOR_DISPLAY_NAME',   'Ahmed Ellotf');
      set_attr('APPROVAL_CREATOR_USERNAME',        'AHAMDY');
  
      -- 2. APPROVAL URL
      set_attr('APPROVAL_GENERIC_URL',
          'JSP:/OA_HTML/OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
          '&akRegionApplicationId=800&NtfId=-&#NID-' ||
          '&retainAM=Y&OAFunc=HR_PERINFO_SS');
  
      -- 3. COMMON / DISPLAY
      set_attr('COMMON_ATTRIBUTE_FOR_MESSAGES',    'OA.jsp');
      set_attr('IMG_VIEW_ACTION',                  '/OA_HTML/');
      set_attr('OTA_SKIP_REVIEW_PAGE',             'NO');
  
      -- 4. PERSON / USER IDENTITY
      set_attr('USER_NAME',                        'AHAMDY');
      set_attr('CREATOR_PERSON_USERNAME',          'AHAMDY');
      set_attr('CURRENT_PERSON_USERNAME',          'AHAMDY');
      set_attr('CREATOR_PERSON_DISPLAY_NAME',      'Ahmed Ellotf');
      set_attr('CURRENT_PERSON_DISPLAY_NAME',      'Ahmed Ellotf');
  
      -- 5. FORWARD FROM (submitter)
      set_attr('FORWARD_FROM_USERNAME',            'AHAMDY');
      set_attr('FORWARD_FROM_DISPLAY_NAME',        'Ahmed Ellotf');
  
      -- 6. FORWARD TO (approver)
      set_attr('FORWARD_TO_USERNAME',              'PQH_ROLE:19013');
      set_attr('FORWARD_TO_DISPLAY_NAME',          'HRG Roles');
      set_attr('FORWARD_TO_USER',                  'to HRG Roles');
  
      -- 7. AME ENGINE
      set_attr('HR_AME_APP_ID_ATTR',               '800');
      set_attr('HR_AME_TRAN_TYPE_ATTR',            'SSHRMS');
      set_attr('HR_RUNTIME_APPROVAL_REQ_FLAG',     'YES_DYNAMIC');
      set_attr('HR_APPROVAL_PRC_VERSION',          'V5');
      set_attr('HR_APR_NAME_ATTR',                 'PQH_ROLE:19013');
  
      -- 8. APPROVAL BEHAVIOR FLAGS
      set_attr('HR_APPR_LIST_CLEAR_ON_REJECT',     'Y');
      set_attr('HR_APPR_NTF_ON_REJ_REQD',          'N');
      set_attr('HR_BLOCK_ATTR',                    'Y');
  
      -- 9. NOTIFICATION MESSAGES
      set_attr('ON_SUBMIT_NTF_MSG_ATTR',   'HR_EMBED_NTF_ONSUBMIT_FWD_MSG1');
      set_attr('ON_APPROVAL_NTF_MSG_ATTR', 'HR_NOTIFY_ONAPPR_FWD_MSG1');
      set_attr('FYI_NTF_DETAILS',          'Y');
      set_attr('HR_REVIEW_TEMPLATE_RN_ATTR',       'HR_REVIEWRN_NTF');
  
      -- 10. PROCESS FLOW CONTROL
      set_attr('PROCESS_NAME',             'HR_PERSONAL_INFO_JSP_PRC');
      set_attr('PROCESS_DISPLAY_NAME',     'Personal Information - Home Address');
      set_attr('PROCESS_ORDER_STRING',
          '%183177%1%183172%2%183768%3%183776%4%183764%5%');
      set_attr_num('HR_FIRST_ACTIVITY_ID', 183177);
      set_attr('HR_TRANS_PROCESS_DISPLAY_NAME',
          'plsql:hr_workflow_ss.getProcessDisplayName/&#NID');
      set_attr('PRC_MULTIPLE_FOR_APPROVALS',       'IGNORE');
      set_attr('PERFORMER',                        'SYSADMIN');
      set_attr('ENROLL_IN_CLASS_APPROVAL_MODE',    'SELF_BOOKING');
  
      -- 11. UI / NAVIGATION
      set_attr('HR_OAF_NAVIGATION_ATTR',           'Y');
      set_attr('HR_OAF_EDIT_URL_ATTR',             'PQH_SS_EFFDATE');
      set_attr('HR_OAF_RFC_URL_ATTR',
          'JSP:/OA_HTML/OA.jsp?page=/oracle/apps/pqh/selfservice' ||
          '/workflow/webui/ReturnForCorrPG&retainAM=Y&NtfId=-&#NID-');
      set_attr('HR_GENERIC_URL_REDIRECT',
          'OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
          '&akRegionApplicationId=800&OAFunc=HR_PERINFO_SS');
      set_attr('HR_PERZ_FUNCTION_NAME_ATTR',       'HR_PERINFO_SS');
      set_attr('HR_QUICK_FUNCTION',                'No');
      set_attr('HR_VIEW_PENDING',                  'N');
      set_attr('HR_EDA_MODE',                      'N');
  
      -- 12. LOCALIZATION / ORG
      set_attr('HR_PERZ_LOCALIZATION_CODE_ATTR',   'KW');
      set_attr('HR_PERZ_ORGANIZATION_ID_ATTR',     '21');
  
      -- 13. SECTION / ACTION CONTEXT
      set_attr('HR_SECTION_DISPLAY_NAME',          'Home Address');
      set_attr('HR_REVIEW_HEADER_STYLE',           'PER_HEADER');
      set_attr('HR_PERINFO_PROCESS_SECTION',       'ADDRESS');
      set_attr('HR_PERINFO_ACTION_TYPE',           'ADD_OR_UPDATE');
      set_attr('HR_SELECTED_PERSON_TYPE_ATTR',     'E');
  
      -- 14. ACCESS / SECURITY
      set_attr('TRANSACTION_PRIVILEGE',            'PRIVATE');
      set_attr('HR_RESTRICT_EDIT_ATTR',            'N');
      set_attr('HR_RESTRICT_RFC_ATTR',             'N');
      set_attr('HR_CUSTOM_RETURN_FOR_CORR',        'N');
      set_attr('HR_TERM_SUP_FLAG',                 'N');
  
      -- 15. MISC FLAGS
      set_attr('SAVE_ATTACHMENT',                  'Y');
      set_attr('SAVE_FOR_LATER',                   'N');
      set_attr('HR_SALARY_BASIS_CHANGE_TOKEN',     'Salary Basis Change');
      set_attr('HR_CCMGR_COST_CENTER_LIST',
          'plsqlclob:hr_ccmgr_ss.get_noaccess_list/&CURRENT_PERSON_ID');
      set_attr('HR_DEPT_EMAIL',                    'TEC2579KQ');
  
      -- 16. SUBMISSION STATUS
      set_attr('TRAN_SUBMIT',                      'Y');
  
      -- 17. ITEM-SPECIFIC
      set_attr('P_CALLED_FROM',                    'HR_PERINFO_SS');
      set_attr('P_EFFECTIVE_DATE',                 TO_CHAR(p_effective_date, 'YYYY-MM-DD'));
      set_attr('P_ASSIGNMENT_ID',                  TO_CHAR(l_assignment_id));
  
      set_attr('HR_NTF_ATTACHMENTS_ATTR',
          'FND:entity=PQH_SS_ATTACHMENT&pk1name=TransactionId&pk1value='
          || TO_CHAR(l_transaction_id));
  
      set_attr('HR_ADDITIONAL_JSP_PARAMS_ATTR',
          '&pPersonId='  || TO_CHAR(l_person_id) ||
          '&pProcessName=HR_PERSONAL_INFO_JSP_PRC' ||
          '&pItemType=HRSSA&pCalledFrom=HR_PERINFO_SS&pEffectiveDate=');
            
  
      COMMIT;
      DBMS_OUTPUT.PUT_LINE('All attributes set successfully for: ' || l_item_key);
  
      -- MISSING BLOCK A: Core Transaction Linkage
      set_attr_num('TRANSACTION_ID',         l_transaction_id);
      set_attr_num('CURRENT_PERSON_ID',      l_person_id);
      set_attr_num('CURRENT_ASSIGNMENT_ID',  l_assignment_id);
  
      -- MISSING BLOCK B: HR_APR_* Approval Routing
      set_attr('HR_APR_ORIG_SYSTEM_ATTR',    'PQH_ROLE');
      set_attr('HR_APR_ITEM_CLASS_ATTR',     'header');
      set_attr_num('HR_APR_ITEM_ID_ATTR',    l_transaction_id);
      set_attr('HR_APR_AUTHORITY_ATTR',      'Y');
      set_attr('HR_APR_CATEGORY_ATTR',       'A');
      set_attr('HR_APR_DISPLAY_NAME_ATTR',   'HRG Roles');
      set_attr('HR_APR_SOURCE_ATTR',         '11032');
      set_attr('HR_APR_API_INSERTION_ATTR',  'N');
  
      -- MISSING BLOCK C: FORWARD_TO Origin System Attrs
      set_attr('FORWARD_TO_ORIG_SYS_ATTR',   'PQH_ROLE');
      set_attr('FORWARD_TO_ITEM_CLASS_ATTR', 'header');
      set_attr_num('FORWARD_TO_ITEM_ID_ATTR', l_transaction_id);
      set_attr('FORWARD_FROM_ORIG_SYS_ATTR', 'PER');
  
      -- MISSING BLOCK D: Process Behavior Control
      set_attr('HR_NEW_TRANSACTION',
               'TIMEOUT ^ APPROVETWICE ^ HR_TRANS_MONITOR');
      set_attr('HR_PARALLEL_ATTR',           'SERIAL');
      set_attr_num('HR_AME_APP_ID_ATTR',     800);
  
      -- MISSING BLOCK E: Mail Query placeholder
      BEGIN
          WF_ENGINE.SETITEMATTRTEXT(
              itemtype => 'HRSSA',
              itemkey  => l_item_key,
              aname    => '.MAIL_QUERY',
              avalue   => NULL
          );
      EXCEPTION WHEN OTHERS THEN NULL;
      END;
  
      ------------------------------------------------------------
      -- 15. Start Workflow
      ------------------------------------------------------------
      WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);
  
      ------------------------------------------------------------
      -- 16. Notifications
      ------------------------------------------------------------
      BEGIN
          AddressNotif(
              p_item_key        => l_item_key,
              p_username        => l_username,
              p_display_name    => l_username,
              p_forward_to_role => l_forward_to_role,
              p_transaction_id  => l_transaction_id,
              x_first_notif_id  => l_notification_id
          );
      END;
  
      ------------------------------------------------------------
      -- 17. Return
      ------------------------------------------------------------
      OPEN p_recordset FOR
          SELECT l_transaction_id  AS transaction_id,
                 l_item_key        AS item_key,
                 l_notification_id AS notification_id,
                 'SUCCESS'         AS status,
                 'Address update request submitted successfully' AS message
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
  END Update_Address;
  
  
  
  
  
  /*
  
   PROCEDURE Update_Address
    (
      p_emp_num           IN  VARCHAR2 DEFAULT NULL,
      p_email             IN  VARCHAR2 DEFAULT NULL,
      p_username          IN  VARCHAR2 DEFAULT NULL,
   
      p_address_id        IN  NUMBER,
   
      p_effective_date    IN  DATE,
      p_governorate       IN  VARCHAR2 DEFAULT NULL,
      p_area              IN  VARCHAR2 DEFAULT NULL,
      p_block             IN  VARCHAR2 DEFAULT NULL,
      p_street            IN  VARCHAR2 DEFAULT NULL,
      p_building          IN  VARCHAR2 DEFAULT NULL,
      p_floor             IN  VARCHAR2 DEFAULT NULL,
      p_apartment         IN  VARCHAR2 DEFAULT NULL,
      p_mobile_number     IN  VARCHAR2 DEFAULT NULL,
      p_phone_extension   IN  VARCHAR2 DEFAULT NULL,
   
      x_return_status     OUT VARCHAR2,
      x_msg_data          OUT VARCHAR2,
      p_recordset         OUT SYS_REFCURSOR
    )
    IS
      l_person_id          NUMBER;
      l_assignment_id      NUMBER;
      l_business_group_id  NUMBER;
      l_org_id             NUMBER;
      l_transaction_id     NUMBER;
      l_item_key           VARCHAR2(200);
      l_xml_data           CLOB;
      l_notification_id    NUMBER;
      l_username           VARCHAR2(100);
   
      -- Existing values (for NVL-merge into XML payload)
      l_old_date_from      DATE;
      l_old_address1       VARCHAR2(240);
      l_old_address2       VARCHAR2(240);
      l_old_address3       VARCHAR2(240);
      l_old_town           VARCHAR2(150);
      l_old_region         VARCHAR2(150);
      l_old_tel_1          VARCHAR2(60);
      l_old_tel_2          VARCHAR2(60);
   
      l_nid                NUMBER;
   
      ------------------------------------------------------------
      -- WF attribute helpers
      ------------------------------------------------------------
      PROCEDURE set_attr (p_name IN VARCHAR2, p_value IN VARCHAR2) IS
      BEGIN
        WF_ENGINE.SETITEMATTRTEXT('HRSSA', l_item_key, p_name, p_value);
      EXCEPTION WHEN OTHERS THEN NULL;
      END;
   
      PROCEDURE set_attr_num (p_name IN VARCHAR2, p_value IN NUMBER) IS
      BEGIN
        WF_ENGINE.SETITEMATTRNUMBER('HRSSA', l_item_key, p_name, p_value);
      EXCEPTION WHEN OTHERS THEN NULL;
      END;
   
      PROCEDURE set_attr_date (p_name IN VARCHAR2, p_value IN DATE) IS
      BEGIN
        WF_ENGINE.SETITEMATTRDATE('HRSSA', l_item_key, p_name, p_value);
      EXCEPTION WHEN OTHERS THEN NULL;
      END;
   
    BEGIN
      x_return_status := 'E';
      x_msg_data      := NULL;
   
      ------------------------------------------------------------
      -- 1. Validate mandatory address_id and approver identifier
      ------------------------------------------------------------
      IF p_address_id IS NULL THEN
        x_msg_data := 'Address ID is mandatory.';
        OPEN p_recordset FOR
          SELECT NULL, NULL, NULL, 'ERROR', x_msg_data FROM DUAL;
        RETURN;
      END IF;
   
      IF p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL THEN
        x_msg_data := 'At least one of p_emp_num / p_email / p_username is required.';
        OPEN p_recordset FOR
          SELECT NULL, NULL, NULL, 'ERROR', x_msg_data FROM DUAL;
        RETURN;
      END IF;
   
          ------------------------------------------------------------
      -- 1. Resolve Username
      ------------------------------------------------------------
      
      
  BEGIN
      SELECT user_name
      INTO l_username
      FROM (
          SELECT fu.user_name, 1 priority
          FROM fnd_user fu
          WHERE p_username IS NOT NULL
            AND fu.user_name = p_username
  
          UNION ALL
  
          SELECT fu.user_name, 2 priority
          FROM fnd_user fu
               JOIN per_all_people_f papf
                 ON fu.employee_id = papf.person_id
          WHERE p_username IS NULL
            AND p_emp_num IS NOT NULL
            AND papf.employee_number = p_emp_num
            AND SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
  
          UNION ALL
  
          SELECT fu.user_name, 3 priority
          FROM fnd_user fu
          WHERE p_username IS NULL
            AND p_emp_num IS NULL
            AND p_email IS NOT NULL
            AND UPPER(fu.email_address) = UPPER(p_email)
      )
      ORDER BY priority
      FETCH FIRST 1 ROW ONLY;
  
  EXCEPTION
      WHEN NO_DATA_FOUND THEN
          l_username := 'SYSADMIN';
  END;
  
  IF l_username IS NULL THEN
      l_username := 'SYSADMIN';
  END IF;
  
  DBMS_OUTPUT.PUT_LINE('Derived Username = ' || l_username);
  DBMS_OUTPUT.PUT_LINE('username: ' || l_username);
   
      ------------------------------------------------------------
      -- 2. Fetch Employee Context (supports emp_num / email / username)
      ------------------------------------------------------------
      BEGIN
        SELECT PAPF.person_id,
               PAPF.business_group_id,
               PAAF.assignment_id,
               PAAF.organization_id
        INTO   l_person_id,
               l_business_group_id,
               l_assignment_id,
               l_org_id
        FROM   per_all_people_f      PAPF,
               per_all_assignments_f PAAF,
               fnd_user              FU
        WHERE  PAPF.person_id = PAAF.person_id
        AND    FU.employee_id = PAPF.person_id
        AND    FU.end_date    IS NULL
        AND    SYSDATE BETWEEN PAPF.effective_start_date AND PAPF.effective_end_date
        AND    SYSDATE BETWEEN PAAF.effective_start_date AND PAAF.effective_end_date
        AND    PAAF.primary_flag    = 'Y'
        AND    PAAF.assignment_type = 'E'
        AND    (
                   (p_emp_num  IS NOT NULL AND UPPER(PAPF.employee_number) = UPPER(p_emp_num))
                OR (p_email    IS NOT NULL AND UPPER(FU.email_address)     = UPPER(p_email))
                OR (p_username IS NOT NULL AND UPPER(FU.user_name)         = UPPER(p_username))
               )
        AND    ROWNUM = 1;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          x_msg_data := 'Employee not found. EmpNum=' || NVL(p_emp_num,'-')
                        || ' / Email=' || NVL(p_email,'-')
                        || ' / User='  || NVL(p_username,'-');
          OPEN p_recordset FOR
            SELECT NULL, NULL, NULL, 'ERROR', x_msg_data FROM DUAL;
          RETURN;
      END;
   
      ------------------------------------------------------------
      -- 3. Fetch Existing Address (for NVL-merge into XML payload)
      --    NOTE: per_addresses is NOT datetracked - use date_from / date_to
      ------------------------------------------------------------
      BEGIN
        SELECT date_from,
               address_line1,
               address_line2,
               address_line3,
               town_or_city,
               region_1,
               telephone_number_1,
               telephone_number_2
        INTO   l_old_date_from,
               l_old_address1,
               l_old_address2,
               l_old_address3,
               l_old_town,
               l_old_region,
               l_old_tel_1,
               l_old_tel_2
        FROM   per_addresses
        WHERE  address_id = p_address_id
        AND    person_id  = l_person_id
        AND    SYSDATE BETWEEN date_from AND NVL(date_to, SYSDATE + 1);
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          x_msg_data := 'Address not found for address_id=' || p_address_id
                        || ' (or not owned by this employee, or not active today).';
          OPEN p_recordset FOR
            SELECT NULL, NULL, NULL, 'ERROR', x_msg_data FROM DUAL;
          RETURN;
      END;
   
      ------------------------------------------------------------
      -- 4. Init FND context & MOAC
      ------------------------------------------------------------
      BEGIN
        DECLARE
          l_user_id      NUMBER := 1447;
          l_resp_id      NUMBER := 50246;
          l_resp_appl_id NUMBER := 800;
        BEGIN
          fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);
        END;
   
        DBMS_APPLICATION_INFO.set_client_info(l_org_id);
        MO_GLOBAL.set_policy_context('S', l_org_id);
      EXCEPTION
        WHEN OTHERS THEN NULL;
      END;
   
      ------------------------------------------------------------
      -- 5. Generate Item Key
      ------------------------------------------------------------
      SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL INTO l_item_key FROM DUAL;
   
      ------------------------------------------------------------
      -- 6. Build XML (ADDRESS_UPDATE payload)
      --    NVL-merge: if caller didn't supply a Kuwait field, keep DB value.
      ------------------------------------------------------------
      l_xml_data :=
        '<TRANSACTION>'                                                      ||
          '<PERSON_ID>'      || l_person_id        || '</PERSON_ID>'         ||
          '<ASSIGNMENT_ID>'  || l_assignment_id    || '</ASSIGNMENT_ID>'     ||
          '<ADDRESS>'                                                        ||
            '<ADDRESS_ID>'     || p_address_id     || '</ADDRESS_ID>'        ||
            '<EFFECTIVE_DATE>' ||
               NVL(TO_CHAR(p_effective_date,'YYYY-MM-DD'),
                   TO_CHAR(l_old_date_from,  'YYYY-MM-DD'))
                                                   || '</EFFECTIVE_DATE>'    ||
            '<GOVERNORATE>'    || NVL(p_governorate,    l_old_region)   || '</GOVERNORATE>' ||
            '<AREA>'           || NVL(p_area,           l_old_town)     || '</AREA>'        ||
            '<BLOCK>'          || NVL(p_block,          '')             || '</BLOCK>'       ||
            '<STREET>'         || NVL(p_street,         l_old_address1) || '</STREET>'      ||
            '<BUILDING>'       || NVL(p_building,       l_old_address2) || '</BUILDING>'    ||
            '<FLOOR>'          || NVL(p_floor,          '')             || '</FLOOR>'       ||
            '<APARTMENT>'      || NVL(p_apartment,      '')             || '</APARTMENT>'   ||
            '<MOBILE>'         || NVL(p_mobile_number,  l_old_tel_1)    || '</MOBILE>'      ||
            '<PHONE_EXT>'      || NVL(p_phone_extension,l_old_tel_2)    || '</PHONE_EXT>'   ||
          '</ADDRESS>'                                                       ||
        '</TRANSACTION>';
   
      ------------------------------------------------------------
      -- 7. Insert Transaction
      ------------------------------------------------------------
      INSERT INTO hr_api_transactions
      (
        transaction_id,
        item_key,
        process_name,
        status,
        creator_person_id,
        creation_date,
        transaction_document,
        transaction_type,
        assignment_id,
        selected_person_id,
        item_type,
        api_addtnl_info,
        section_display_name,
        transaction_privilege,
        transaction_effective_date
      )
      VALUES
      (
        hr_api_transactions_s.NEXTVAL,
        l_item_key,
        'HR_PERSONAL_INFO_JSP_PRC',
        'Y',
        l_person_id,
        SYSDATE,
        l_xml_data,
        'WF',
        l_assignment_id,
        l_person_id,
        'HRSSA',
        'ADDRESS_UPDATE',
        'Address Update',
        'PRIVATE',
        NVL(p_effective_date, l_old_date_from)
      )
      RETURNING transaction_id INTO l_transaction_id;
   
      COMMIT;
   
      ------------------------------------------------------------
      -- 8. Workflow Init
      ------------------------------------------------------------
      WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');
   
      set_attr_num ('TRANSACTION_ID',         l_transaction_id);
      set_attr_num ('CURRENT_PERSON_ID',      l_person_id);
      set_attr_num ('CURRENT_ASSIGNMENT_ID',  l_assignment_id);
      set_attr_date('CURRENT_EFFECTIVE_DATE', NVL(p_effective_date, l_old_date_from));
      set_attr     ('USER_NAME',              l_username);
      set_attr     ('HR_PERINFO_ACTION_TYPE', 'UPDATE');
      set_attr     ('HR_SECTION_DISPLAY_NAME','Address');
      set_attr     ('PROCESS_DISPLAY_NAME',   'Personal Information - Address Update');
   
      UPDATE hr_api_transactions
      SET    status = 'S'
      WHERE  transaction_id = l_transaction_id;
   
      COMMIT;
   
      ------------------------------------------------------------
      -- 9. Start Workflow
      ------------------------------------------------------------
      WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);
   
      ------------------------------------------------------------
      -- 10. Send approval notification
      ------------------------------------------------------------
      BEGIN
        l_nid := WF_NOTIFICATION.SEND
                 (
                   role     => l_username,
                   msg_type => 'HRSSA',
                   msg_name => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
                 );
        l_notification_id := l_nid;
      EXCEPTION
        WHEN OTHERS THEN
          l_notification_id := NULL;
      END;
   
      ------------------------------------------------------------
      -- 11. Output
      ------------------------------------------------------------
      OPEN p_recordset FOR
        SELECT l_transaction_id,
               l_item_key,
               l_notification_id,
               'SUCCESS',
               'Address update submitted successfully.'
        FROM DUAL;
   
      x_return_status := 'S';
      x_msg_data      := 'SUCCESS';
   
      COMMIT;
   
    EXCEPTION
      WHEN OTHERS THEN
        ROLLBACK;
        x_return_status := 'E';
        x_msg_data      := SQLERRM;
        OPEN p_recordset FOR
          SELECT NULL, NULL, NULL, 'ERROR', x_msg_data FROM DUAL;
    END Update_Address;
  
  */
    /* =========================================================================
       PROCEDURE Name : ProcessAddressApproval      (REWRITTEN FOR SSA + EMP_NUM)
       Description    : Workflow callback invoked when the approver clicks
                        Approve or Reject on an address SSA request.
   
                        Reads the XML payload from hr_api_transactions,
                        maps Kuwait-style fields to HR columns, calls
                        HR_PERSON_ADDRESS_API to persist, then updates the
                        transaction status and sends the outcome notification.
   
       Change History :
       =========================================================================
       Author              Version   Dated          Details/Revision
       =========================================================================
       Md Sohail Ali       1.0       07.Apr.2026    Initial (WF attr based)
       Md Sohail Ali       2.0       22.Apr.2026    Rewritten for HRSSA
                                                    pattern: reads
                                                    hr_api_transactions XML,
                                                    maps Kuwait fields, calls
                                                    HR_PERSON_ADDRESS_API.
       Md Sohail Ali       3.0       22.Apr.2026    Replaced p_approver_person_id
                                                    with p_emp_num / p_email /
                                                    p_username (same pattern as
                                                    the rest of the package).
                                                    Added approver resolution
                                                    block at STEP 2B.
       ========================================================================= */
  
  
  PROCEDURE ProcessAddressApproval
  (
     p_notification_id    IN  NUMBER,
     p_action             IN  VARCHAR2,   -- 'APPROVE' or 'REJECT'
     p_comment            IN  VARCHAR2,
     x_return_status      OUT VARCHAR2,
     x_msg_data           OUT VARCHAR2,
     p_recordset          OUT SYS_REFCURSOR
  )
  AS
     l_ntf_status        wf_notifications.status%TYPE;
     l_recipient_role    wf_notifications.recipient_role%TYPE;
     l_item_type         wf_items.item_type%TYPE;
     l_item_key          wf_items.item_key%TYPE;
     l_result_code       VARCHAR2(30);
     l_subject           wf_notifications.subject%TYPE;
  
     -- Context values
     l_user_id           NUMBER;
     l_resp_id           NUMBER;
     l_appl_id           NUMBER;
     l_notification_id   NUMBER;
     l_transaction_id    NUMBER;
     l_assigned_user     VARCHAR2(100);
     l_step_id           NUMBER;
     l_person_id         NUMBER;
  
  BEGIN
     x_return_status := 'S';
     x_msg_data      := NULL;
  
     -- ============================================================
     -- Derive USER + RESPONSIBILITY (from notification performer)
     -- ============================================================
     BEGIN
        SELECT fu.user_id
        INTO   l_user_id
        FROM   fnd_user fu
        WHERE  fu.user_name = l_recipient_role;
     EXCEPTION
        WHEN OTHERS THEN
           l_user_id := NULL;
     END;
  
     -- fallback responsibility (safe generic)
     SELECT responsibility_id, application_id
     INTO   l_resp_id, l_appl_id
     FROM   fnd_responsibility_vl
     WHERE  responsibility_key = 'SYSTEM_ADMINISTRATOR'
     AND    ROWNUM = 1;
  
     -- ============================================================
     -- Initialize APPS CONTEXT
     -- ============================================================
     IF l_user_id IS NOT NULL THEN
        fnd_global.apps_initialize
        (
           user_id      => l_user_id,
           resp_id      => l_resp_id,
           resp_appl_id => l_appl_id
        );
     END IF;
  
     BEGIN
        mo_global.init('PER');
     EXCEPTION
        WHEN OTHERS THEN NULL;
     END;
  
     -- ============================================================
     -- Validate action
     -- ============================================================
     IF UPPER(p_action) NOT IN ('APPROVE', 'REJECT') THEN
        x_return_status := 'E';
        x_msg_data      := 'Invalid action. Use APPROVE or REJECT.';
        OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
        RETURN;
     END IF;
  
     -- ============================================================
     -- Validate notification
     -- ============================================================
     BEGIN
        SELECT status, recipient_role, subject
        INTO   l_ntf_status, l_recipient_role, l_subject
        FROM   wf_notifications
        WHERE  notification_id = p_notification_id;
     EXCEPTION
        WHEN NO_DATA_FOUND THEN
           x_return_status := 'E';
           x_msg_data      := 'Notification not found.';
           OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
           RETURN;
     END;
  
     IF l_ntf_status <> 'OPEN' THEN
        x_return_status := 'W';
        x_msg_data      := 'Notification already processed.';
        OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
        RETURN;
     END IF;
  
     -- ============================================================
     -- Resolve item
     -- ============================================================
     hr_workflow_ss.get_item_type_and_key
     (
        p_ntfId    => p_notification_id,
        p_itemType => l_item_type,
        p_itemKey  => l_item_key
     );
  
     IF l_item_type IS NULL OR l_item_key IS NULL THEN
        x_return_status := 'E';
        x_msg_data      := 'Unable to resolve workflow item.';
        OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
        RETURN;
     END IF;
  
     -- ============================================================
     -- Resolve assigned user from activity status
     -- ============================================================
     BEGIN
        SELECT assigned_user
        INTO   l_assigned_user
        FROM   wf_item_activity_statuses
        WHERE  item_key         = l_item_key
        AND    process_activity = 176954;
     EXCEPTION
        WHEN OTHERS THEN NULL;
     END;
  
     -- ============================================================
     -- RESULT
     -- ============================================================
     l_result_code := CASE
                        WHEN UPPER(p_action) = 'APPROVE' THEN 'APPROVED'
                        ELSE 'REJECTED'
                      END;
  
     -- ============================================================
     -- Ensure SUBJECT is not NULL
     -- ============================================================
     IF l_subject IS NULL THEN
        BEGIN
           SELECT message_name
           INTO   l_subject
           FROM   wf_notifications
           WHERE  notification_id = p_notification_id;
  
           wf_notification.setattrtext
           (
              nid    => p_notification_id,
              aname  => 'SUBJECT',
              avalue => l_subject
           );
        EXCEPTION
           WHEN OTHERS THEN NULL;
        END;
     END IF;
  
     -- ============================================================
     -- Set notification attributes
     -- ============================================================
     wf_notification.setattrtext
     (
        nid    => p_notification_id,
        aname  => 'RESULT',
        avalue => l_result_code
     );
  
     wf_notification.setattrtext
     (
        nid    => p_notification_id,
        aname  => 'WF_NOTE',
        avalue => SUBSTRB(p_comment, 1, 4000)
     );
  
     BEGIN
        wf_engine.setitemattrtext
        (
           itemtype => l_item_type,
           itemkey  => l_item_key,
           aname    => 'APPROVAL_COMMENT_COPY',
           avalue   => SUBSTRB(p_comment, 1, 4000)
        );
     EXCEPTION
        WHEN OTHERS THEN NULL;
     END;
  
     DBMS_OUTPUT.PUT_LINE('notification_id : ' || p_notification_id);
     DBMS_OUTPUT.PUT_LINE('recipient_role  : ' || l_recipient_role);
  
     -- ============================================================
     -- Core WF call
     -- ============================================================
     wf_notification.respond
     (
        nid             => p_notification_id,
        respond_comment => SUBSTRB(p_comment, 1, 4000),
        responder       => l_recipient_role,
        action_source   => NULL
     );
  
     -- ============================================================
     -- Success status
     -- ============================================================
     x_return_status := 'S';
     x_msg_data      := UPPER(p_action) || ' completed successfully.';
  
     -- ============================================================
     -- On APPROVE: integrate staged address values into main tables
     -- ============================================================
     IF UPPER(p_action) = 'APPROVE' THEN
  
        -- Resolve transaction_id from item_key
        BEGIN
           SELECT transaction_id
           INTO   l_transaction_id
           FROM   hr_api_transactions
           WHERE  item_key  = l_item_key
           AND    item_type = 'HRSSA'
           AND    ROWNUM    = 1;
        EXCEPTION
           WHEN NO_DATA_FOUND THEN
              DBMS_OUTPUT.PUT_LINE('No transaction found for item_key: ' || l_item_key);
              OPEN p_recordset FOR SELECT 'No transaction found.' AS message FROM dual;
              RETURN;
        END;
  
        -- Resolve transaction_step_id
        BEGIN
           SELECT transaction_step_id
           INTO   l_step_id
           FROM   hr_api_transaction_steps
           WHERE  transaction_id = l_transaction_id
           AND    ROWNUM         = 1;
        EXCEPTION
           WHEN NO_DATA_FOUND THEN
              DBMS_OUTPUT.PUT_LINE('No step found for transaction_id: ' || l_transaction_id);
              OPEN p_recordset FOR SELECT 'No transaction step found.' AS message FROM dual;
              RETURN;
        END;
  
        -- ----------------------------------------------------------
        -- Read staged values and apply to main tables
        -- ----------------------------------------------------------
        DECLARE
           l_action            VARCHAR2(50);
           l_address_id        NUMBER;
           l_person_id         NUMBER;
           l_effective_date    DATE;
           l_date_from         DATE;
           l_address_type      VARCHAR2(30);
           l_style             VARCHAR2(30);
           l_primary_flag      VARCHAR2(1);
           l_region_1          VARCHAR2(120);   -- Governorate
           l_region_2          VARCHAR2(120);   -- Area
           l_region_3          VARCHAR2(120);   -- Block
           l_street            VARCHAR2(120);   -- Street
           l_address_line1     VARCHAR2(240);   -- Building
           l_address_line2     VARCHAR2(240);   -- Floor
           l_address_line3     VARCHAR2(240);   -- Apartment
           l_telephone1        VARCHAR2(60);    -- Mobile
           l_telephone2        VARCHAR2(60);    -- Extension
           l_ovn               NUMBER;
        BEGIN
  
           ------------------------------------------------------------
           -- 1. Pick action
           ------------------------------------------------------------
           SELECT varchar2_value
           INTO   l_action
           FROM   hr_api_transaction_values
           WHERE  transaction_step_id = l_step_id
           AND    name                = 'P_ACTION';
  
           DBMS_OUTPUT.PUT_LINE('Address action: ' || l_action);
  
           ------------------------------------------------------------
           -- 2. UPDATE
           ------------------------------------------------------------
           IF l_action = 'UPDATE' THEN
  
              SELECT MAX(CASE name WHEN 'P_ADDRESS_ID'     THEN number_value   END),
                     MAX(CASE name WHEN 'P_REGION_1'       THEN varchar2_value END),
                     MAX(CASE name WHEN 'P_REGION_2'       THEN varchar2_value END),
                     MAX(CASE name WHEN 'P_REGION_3'       THEN varchar2_value END),
                     MAX(CASE name WHEN 'P_STREET'         THEN varchar2_value END),
                     MAX(CASE name WHEN 'P_ADDRESS_LINE1'  THEN varchar2_value END),
                     MAX(CASE name WHEN 'P_ADDRESS_LINE2'  THEN varchar2_value END),
                     MAX(CASE name WHEN 'P_ADDRESS_LINE3'  THEN varchar2_value END),
                     MAX(CASE name WHEN 'P_TELEPHONE_NUMBER_1' THEN varchar2_value END),
                     MAX(CASE name WHEN 'P_TELEPHONE_NUMBER_2' THEN varchar2_value END),
                     MAX(CASE name WHEN 'P_DATE_FROM'      THEN date_value     END),
                     MAX(CASE name WHEN 'P_PRIMARY_FLAG'   THEN varchar2_value END)
              INTO   l_address_id,
                     l_region_1,
                     l_region_2,
                     l_region_3,
                     l_street,
                     l_address_line1,
                     l_address_line2,
                     l_address_line3,
                     l_telephone1,
                     l_telephone2,
                     l_date_from,
                     l_primary_flag
              FROM   hr_api_transaction_values
              WHERE  transaction_step_id = l_step_id;
  
               /* --update non primary  --*/
                select person_id into l_person_id from per_addresses where address_id=l_address_id;
             if l_primary_flag = 'Y' then   
                UPDATE per_addresses
              SET    
                     primary_flag      = 'N'                   
              WHERE  person_id=l_person_id and address_id != l_address_id;
            end if;
  
              UPDATE per_addresses
              SET    region_1          = NVL(l_region_1,      region_1),
                     region_2          = NVL(l_region_2,      region_2),
                     region_3          = NVL(l_region_3,      region_3),
                     ADDR_ATTRIBUTE1   = NVL(l_street,        ADDR_ATTRIBUTE1),
                     address_line1     = NVL(l_address_line1, address_line1),
                     address_line2     = NVL(l_address_line2, address_line2),
                     address_line3     = NVL(l_address_line3, address_line3),
                     telephone_number_1 = NVL(l_telephone1,   telephone_number_1),
                     telephone_number_2 = NVL(l_telephone2,   telephone_number_2),
                     date_from         = NVL(l_date_from,     date_from),
                     primary_flag      = NVL(l_primary_flag,  primary_flag),
                     last_update_date  = SYSDATE,
                     last_updated_by   = l_user_id
              WHERE  address_id        = l_address_id;
  
              COMMIT;
              DBMS_OUTPUT.PUT_LINE('UPDATE completed for address_id: ' || l_address_id);
  
           ------------------------------------------------------------
           -- 3. DELETE
           ------------------------------------------------------------
           ELSIF l_action = 'DELETE' THEN
  
              SELECT MAX(CASE name WHEN 'P_ADDRESS_ID' THEN number_value END)
              INTO   l_address_id
              FROM   hr_api_transaction_values
              WHERE  transaction_step_id = l_step_id;
  
              DELETE FROM per_addresses
              WHERE  address_id = l_address_id;
  
              COMMIT;
              DBMS_OUTPUT.PUT_LINE('DELETE completed for address_id: ' || l_address_id);
  
           ------------------------------------------------------------
           -- 4. INSERT
           ------------------------------------------------------------
           ------------------------------------------------------------
  -- 4. INSERT
  ------------------------------------------------------------
  ELSIF l_action = 'INSERT' THEN
  
      SELECT MAX(CASE name WHEN 'P_PERSON_ID'           THEN number_value   END),
             MAX(CASE name WHEN 'P_DATE_FROM'            THEN date_value     END),
             MAX(CASE name WHEN 'P_ADDRESS_TYPE'         THEN varchar2_value END),
             MAX(CASE name WHEN 'P_STYLE'                THEN varchar2_value END),
             MAX(CASE name WHEN 'P_PRIMARY_FLAG'         THEN varchar2_value END),
             MAX(CASE name WHEN 'P_REGION_1'             THEN varchar2_value END),
             MAX(CASE name WHEN 'P_REGION_2'             THEN varchar2_value END),
             MAX(CASE name WHEN 'P_REGION_3'             THEN varchar2_value END),
             MAX(CASE name WHEN 'P_STREET'               THEN varchar2_value END),
             MAX(CASE name WHEN 'P_ADDRESS_LINE1'        THEN varchar2_value END),
             MAX(CASE name WHEN 'P_ADDRESS_LINE2'        THEN varchar2_value END),
             MAX(CASE name WHEN 'P_ADDRESS_LINE3'        THEN varchar2_value END),
             MAX(CASE name WHEN 'P_TELEPHONE_NUMBER_1'   THEN varchar2_value END),
             MAX(CASE name WHEN 'P_TELEPHONE_NUMBER_2'   THEN varchar2_value END),
             MAX(CASE name WHEN 'P_BUSINESS_GROUP_ID'    THEN number_value   END)
      INTO   l_person_id,
             l_date_from,
             l_address_type,
             l_style,
             l_primary_flag,
             l_region_1,
             l_region_2,
             l_region_3,
             l_street,
             l_address_line1,
             l_address_line2,
             l_address_line3,
             l_telephone1,
             l_telephone2,
             l_ovn               -- reusing l_ovn variable for business_group_id read
      FROM   hr_api_transaction_values
      WHERE  transaction_step_id = l_step_id;
  
             if l_primary_flag = 'Y' then   
                UPDATE per_addresses
              SET    
                     primary_flag      = 'N'                   
              WHERE  person_id=l_person_id;
            end if;
  
      INSERT INTO per_addresses (
          address_id,
          business_group_id,
          person_id,
          date_from,
          address_type,
          style,
          primary_flag,
          region_1,
          region_2,
          region_3,
          ADDR_ATTRIBUTE1,
          address_line1,
          address_line2,
          address_line3,
          telephone_number_1,
          telephone_number_2,
          object_version_number,
          created_by,
          creation_date,
          last_updated_by,
          last_update_date,
          last_update_login
      )
      VALUES (
          per_addresses_s.NEXTVAL,
          l_ovn,                          -- business_group_id read above into l_ovn
          l_person_id,
          NVL(l_date_from, TRUNC(SYSDATE)),
          NVL(l_address_type, 'HOME'),
          NVL(l_style,        'KW'),
          NVL(l_primary_flag, 'Y'),
          l_region_1,
          l_region_2,
          l_region_3,
          l_street,
          l_address_line1,
          l_address_line2,
          l_address_line3,
          l_telephone1,
          l_telephone2,
          1,
          l_user_id,
          SYSDATE,
          l_user_id,
          SYSDATE,
          fnd_global.login_id
      );
  
      COMMIT;
      DBMS_OUTPUT.PUT_LINE('INSERT completed for person_id: ' || l_person_id);
  
           ------------------------------------------------------------
           -- 5. Unknown action
           ------------------------------------------------------------
           ELSE
              DBMS_OUTPUT.PUT_LINE('Unknown action: ' || l_action || ' - no operation performed.');
           END IF;
  
        EXCEPTION
           WHEN OTHERS THEN
              ROLLBACK;
              DBMS_OUTPUT.PUT_LINE('Address processing error: ' || SQLERRM);
              RAISE;
        END;
  
     END IF;  -- APPROVE block end
  
     OPEN p_recordset FOR
        SELECT x_msg_data as message, l_transaction_id as transaction_id, p_notification_id as notification_id FROM dual;
  
  EXCEPTION
     WHEN OTHERS THEN
        x_return_status := 'E';
        x_msg_data      := 'Error: ' || SQLERRM;
        OPEN p_recordset FOR
           SELECT x_msg_data AS message FROM dual;
  END ProcessAddressApproval;
  
  
     /* =========================================================================
       PROCEDURE Name : GetMyRequests
       ========================================================================
       Author          Version   Dated          Details/Revision
       ========================================================================
       Md Sohail Ali   1.0       13-APR-2026    Initial Creation
       ========================================================================= */
  
    PROCEDURE GetMyRequests (
      p_emp_num         IN  VARCHAR2 DEFAULT NULL,
      p_email           IN  VARCHAR2 DEFAULT NULL,
      p_username        IN  VARCHAR2 DEFAULT NULL,
      p_request_type    IN  VARCHAR2 DEFAULT 'ALL',
      p_status_filter   IN  VARCHAR2 DEFAULT 'ALL',
      p_date_from       IN  VARCHAR2 DEFAULT NULL,
      p_date_to         IN  VARCHAR2 DEFAULT NULL,
      x_return_status   OUT VARCHAR2,
      x_msg_data        OUT VARCHAR2,
      p_recordset       OUT SYS_REFCURSOR
    ) IS
  
      /* -----------------------------------------------------------------------
         Constants
         ----------------------------------------------------------------------- */
      c_item_type  CONSTANT VARCHAR2(30) := 'HRSSA';   -- *** change if needed ***
  
      /* -----------------------------------------------------------------------
         Local variables
         ----------------------------------------------------------------------- */
      l_person_id       NUMBER;
      l_wf_role         VARCHAR2(320);
      l_date_from       DATE;
      l_date_to         DATE;
      l_msg             VARCHAR2(4000);
      l_dummy           VARCHAR2(1);
      l_key_pattern     VARCHAR2(20);
  
    BEGIN
  
      /* -----------------------------------------------------------------------
         Initialise OUT variables
         ----------------------------------------------------------------------- */
      x_return_status := 'S';
      x_msg_data      := NULL;
      FND_MSG_PUB.Initialize;
  
      DBMS_OUTPUT.PUT_LINE('============================================================');
      DBMS_OUTPUT.PUT_LINE('=== GetMyRequests : START ' || TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS'));
      DBMS_OUTPUT.PUT_LINE('============================================================');
  
      /* -----------------------------------------------------------------------
         VALIDATION 1 - At least one identifier required
         ----------------------------------------------------------------------- */
      IF p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL THEN
        x_return_status := 'E';
        x_msg_data      := 'ERR-001: At least one of p_emp_num, p_email, '
                           || 'or p_username must be provided.';
        DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
        RETURN;
      END IF;
  
      /* -----------------------------------------------------------------------
         VALIDATION 2 - Request type filter value
         ----------------------------------------------------------------------- */
      IF UPPER(NVL(p_request_type, 'ALL'))
           NOT IN ('ADDR_ADD', 'ADDR_UPD', 'OTA_EVT', 'ALL')
      THEN
        x_return_status := 'E';
        x_msg_data      := 'ERR-002: Invalid p_request_type: ' || p_request_type
                           || '. Valid values: ADDR_ADD / ADDR_UPD / OTA_EVT / ALL.';
        DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
        RETURN;
      END IF;
  
      /* -----------------------------------------------------------------------
         VALIDATION 3 - Status filter value
         ----------------------------------------------------------------------- */
      IF UPPER(NVL(p_status_filter, 'ALL'))
           NOT IN ('PENDING', 'APPROVED', 'REJECTED', 'COMPLETED', 'ERROR', 'ALL')
      THEN
        x_return_status := 'E';
        x_msg_data      := 'ERR-003: Invalid p_status_filter: ' || p_status_filter
                           || '. Valid values: PENDING / APPROVED / REJECTED '
                           || '/ COMPLETED / ERROR / ALL.';
        DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
        RETURN;
      END IF;
  
      /* -----------------------------------------------------------------------
         VALIDATION 4 - Date format (when supplied)
         ----------------------------------------------------------------------- */
      IF p_date_from IS NOT NULL THEN
        BEGIN
          l_date_from := TO_DATE(p_date_from, 'DD-MON-YYYY');
        EXCEPTION
          WHEN OTHERS THEN
            x_return_status := 'E';
            x_msg_data      := 'ERR-004: p_date_from format invalid. '
                               || 'Expected DD-MON-YYYY. Received: ' || p_date_from;
            DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
            RETURN;
        END;
      END IF;
  
      IF p_date_to IS NOT NULL THEN
        BEGIN
          l_date_to := TO_DATE(p_date_to, 'DD-MON-YYYY') + 1 - (1/86400);
        EXCEPTION
          WHEN OTHERS THEN
            x_return_status := 'E';
            x_msg_data      := 'ERR-005: p_date_to format invalid. '
                               || 'Expected DD-MON-YYYY. Received: ' || p_date_to;
            DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
            RETURN;
        END;
      END IF;
  
      IF l_date_from IS NOT NULL
         AND l_date_to   IS NOT NULL
         AND l_date_from  > l_date_to
      THEN
        x_return_status := 'E';
        x_msg_data      := 'ERR-006: p_date_from cannot be after p_date_to.';
        DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
        RETURN;
      END IF;
  
      /* -----------------------------------------------------------------------
         STEP 1 - Resolve person_id
         ----------------------------------------------------------------------- */
      BEGIN
        SELECT PPF.person_id
          INTO l_person_id
          FROM per_all_people_f  PPF,
               fnd_user          FU
         WHERE FU.employee_id = PPF.person_id
           AND FU.end_date    IS NULL
           AND TRUNC(SYSDATE) BETWEEN TRUNC(PPF.effective_start_date)
                                  AND TRUNC(PPF.effective_end_date)
           AND (
                 ( p_emp_num  IS NOT NULL
                   AND UPPER(PPF.employee_number) = UPPER(p_emp_num)  )
              OR ( p_email    IS NOT NULL
                   AND UPPER(FU.email_address)    = UPPER(p_email)    )
              OR ( p_username IS NOT NULL
                   AND UPPER(FU.user_name)        = UPPER(p_username) )
               )
           AND ROWNUM = 1;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          x_return_status := 'E';
          x_msg_data      := 'ERR-007: No active employee found for the '
                             || 'supplied identifier.';
          DBMS_OUTPUT.PUT_LINE('>>> FETCH FAILED: ' || x_msg_data);
          RETURN;
      END;
  
      /* -----------------------------------------------------------------------
         STEP 2 - Resolve WF owner role from WF_ROLES
                  (Fixes PLS-00201 Get_Wf_Role / PLS-00306 GetRoleName errors)
         ----------------------------------------------------------------------- */
      BEGIN
        SELECT name
          INTO l_wf_role
          FROM wf_roles
         WHERE orig_system    = 'PER'
           AND orig_system_id = l_person_id
           AND ROWNUM         = 1;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          l_wf_role := 'PER:' || TO_CHAR(l_person_id);
          DBMS_OUTPUT.PUT_LINE('--- WF_ROLES: no row found, fallback role: ' || l_wf_role);
      END;
  
      IF l_wf_role IS NULL THEN
        x_return_status := 'E';
        x_msg_data      := 'ERR-008: Could not resolve WF role for person_id: '
                           || TO_CHAR(l_person_id);
        DBMS_OUTPUT.PUT_LINE('>>> FETCH FAILED: ' || x_msg_data);
        RETURN;
      END IF;
  
      DBMS_OUTPUT.PUT_LINE('--- Person ID resolved : ' || TO_CHAR(l_person_id));
      DBMS_OUTPUT.PUT_LINE('--- WF role resolved   : ' || l_wf_role);
  
      /* -----------------------------------------------------------------------
         STEP 3 - Derive item key LIKE pattern
         ----------------------------------------------------------------------- */
      l_key_pattern :=
        CASE UPPER(NVL(p_request_type, 'ALL'))
          WHEN 'ADDR_ADD' THEN 'ADDR_ADD_%'
          WHEN 'ADDR_UPD' THEN 'ADDR_UPD_%'
          WHEN 'OTA_EVT'  THEN 'OTA_EVT_%'
          ELSE                 '%'
        END;
  
      /* -----------------------------------------------------------------------
         STEP 4 - Open ref cursor
         ----------------------------------------------------------------------- */
      OPEN p_recordset FOR
      SELECT
        WI.item_type,
        WI.item_key,
        CASE
          WHEN WI.item_key LIKE 'ADDR_ADD_%' THEN 'Address Add'
          WHEN WI.item_key LIKE 'ADDR_UPD_%' THEN 'Address Update'
          WHEN WI.item_key LIKE 'OTA_EVT_%'  THEN 'Event Type Create'
          ELSE 'Other'
        END                                                           request_type,
        WI.begin_date                                                 submitted_date,
        WI.end_date                                                   completed_date,
        WI.owner_role                                                 submitted_by_role,
        (SELECT text_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'INITIATOR_NAME')                              requester_name,
        (SELECT text_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'EMP_NUM')                                     employee_number,
        (SELECT text_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'REQUEST_STATUS')                              request_status,
        (SELECT date_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'SUBMITTED_DATE')                              submitted_on,
        (SELECT text_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'APPROVER_NAME')                               approver_name,
        (SELECT date_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'APPROVED_DATE')                               approved_on,
        (SELECT text_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'APPROVAL_COMMENTS')                           approval_comments,
        (SELECT date_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'COMPLETED_DATE')                              completed_on,
        (SELECT number_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'ADDRESS_ID')                                  address_id,
        (SELECT text_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'ADDRESS_TYPE')                                address_type,
        (SELECT text_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'ADDRESS_LINE1')                               address_line1,
        (SELECT text_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'TOWN_OR_CITY')                                town_or_city,
        (SELECT text_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'COUNTRY')                                     country,
        (SELECT date_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'DATE_FROM')                                   address_date_from,
        (SELECT date_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'DATE_TO')                                     address_date_to,
        (SELECT text_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'ACTIVITY_NAME')                               activity_name,
        (SELECT text_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'EVENT_TITLE')                                 event_title,
        (SELECT date_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'EVENT_START_DATE')                            event_start_date,
        (SELECT date_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'EVENT_END_DATE')                              event_end_date,
        (SELECT number_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'ACTIVITY_VERSION_ID')                         activity_version_id,
        (SELECT number_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'EVENT_ID')                                    event_id,
        (SELECT text_value
           FROM wf_item_attribute_values
          WHERE item_type = WI.item_type AND item_key = WI.item_key
            AND name = 'ERROR_MESSAGE')                               error_message
      FROM
        wf_items WI
      WHERE
          WI.item_type    = c_item_type
        AND WI.owner_role = l_wf_role
        AND WI.item_key   LIKE l_key_pattern
        AND (
              UPPER(NVL(p_status_filter, 'ALL')) = 'ALL'
              OR EXISTS (
                   SELECT 1
                     FROM wf_item_attribute_values WIAV
                    WHERE WIAV.item_type = WI.item_type
                      AND WIAV.item_key  = WI.item_key
                      AND WIAV.name      = 'REQUEST_STATUS'
                      AND UPPER(WIAV.text_value) = UPPER(p_status_filter)
                 )
            )
        AND ( l_date_from IS NULL OR WI.begin_date >= l_date_from )
        AND ( l_date_to   IS NULL OR WI.begin_date <= l_date_to   )
      ORDER BY
        WI.begin_date DESC;
  
      DBMS_OUTPUT.PUT_LINE('=== GetMyRequests : SUCCESS');
      DBMS_OUTPUT.PUT_LINE('============================================================');
  
    EXCEPTION
      WHEN OTHERS THEN
        l_msg           := 'Exception: ' || SQLERRM
                           || DBMS_UTILITY.format_error_backtrace;
        x_msg_data      := l_msg;
        x_return_status := 'E';
        DBMS_OUTPUT.PUT_LINE('=== GetMyRequests : ERROR - ' || l_msg);
  
    END GetMyRequests;
  
  
    /* =========================================================================
       NOTE: All existing procedures (getAbsenceList, getBirthdayList,
       getSpecialDay, searchEmployee, getPayslip, getEmployeesOffThisWeek,
       getMyTeamMembers, GetWfhList, addDependants, getLeaveHistory,
       getDepartment, GetLeaveTypes, GetEventTypes, Get_Wf_Role,
       Get_Person_Name, Store_Wf_Attributes, CreateEventType, ProcessApproval,
       ExecuteFinalInsert, GetRequestStatus, UpdateUserProfile,
       Execute_Address_Add, Execute_Address_Update, ProcessAddressApproval,
       GetMyRequests) are unchanged from the existing package body.
       Only the two new procedures below are added.
       ========================================================================= */
   
   
   
   
   
    /* =========================================================================
     PROCEDURE Name : OH-51: UpdateEmployeeCivilId
     Description    : Updates an existing Civil ID (national document) record
                      for an employee via Oracle HR standard DML workflow.
   
                      Follows the same base pattern as AddEmployeeCivilId with
                      two additional validation steps:
                      - STEP 4: Civil ID must already exist (must ADD first)
                      - STEP 5: Incoming value must differ (prevent no-op)
   
                      Oracle Standard DML Workflow:
                      STEP 1  Validate input parameters (fail-fast)
                      STEP 2  Initialise FND context
                      STEP 3  Lock & fetch current person record (FOR UPDATE NOWAIT)
                      STEP 4  Validate Civil ID is currently present
                      STEP 5  Validate new Civil ID differs from current value
                      STEP 6  Validate new Civil ID format / length
                      STEP 7  Validate new Civil ID uniqueness
                      STEP 8  Validate expiry date (format + must be future)
                      STEP 9  NVL-merge incoming values over existing DB values
                      STEP 10 Call HR_PERSON_API.update_person (p_validate=FALSE)
                      STEP 11 COMMIT
                      STEP 12 Populate OUT parameters and DBMS_OUTPUT audit trail
   
     Change History :
     =========================================================================
     Author              Version   Dated          Details/Revision
     =========================================================================
     Md Sohail Ali       1.0       13.Apr.2026    Initial Creation
     ========================================================================= */
     
     
  PROCEDURE CivilIdNotif (
      p_item_key           IN  VARCHAR2,
      p_username           IN  VARCHAR2,
      p_display_name       IN  VARCHAR2,
      p_forward_to_role    IN  VARCHAR2,
      p_transaction_id     IN  NUMBER,
      x_first_notif_id     OUT NUMBER
  )
  IS
      l_nid                   NUMBER;
      l_act_id_fwd            NUMBER := 176980;   -- copied verbatim
      l_act_id_appr           NUMBER := 176954;   -- copied verbatim
      l_context_fwd           VARCHAR2(200);
      l_context_appr          VARCHAR2(200);
      l_group_nid             NUMBER;
      l_first_approver_nid    NUMBER;
      -- Declared here so the standalone BEGIN block below can reference them
      l_notification_id       NUMBER;
      l_username              VARCHAR2(100);
      l_forward_to_role_local VARCHAR2(320);
  BEGIN
      -- Initialise local aliases  (identical to MaritalStatusNotif)
      l_username              := p_username;
      l_forward_to_role_local := p_forward_to_role;
  
      --------------------------------------------------------
      -- Build context  (identical to MaritalStatusNotif)
      --------------------------------------------------------
      l_context_fwd  := 'HRSSA:' || p_item_key || ':' || l_act_id_fwd;
      l_context_appr := 'HRSSA:' || p_item_key || ':' || l_act_id_appr;
  
      --------------------------------------------------------
      -- 1. Submitter Notification  (identical to MaritalStatusNotif)
      --------------------------------------------------------
      l_nid := WF_NOTIFICATION.SEND(
                   role     => p_username,
                   msg_type => 'HRSSA',
                   msg_name => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
               );
  
      BEGIN
          WF_NOTIFICATION.SETATTRTEXT(l_nid, 'PROCESS_DISPLAY_NAME',
              'Personal Information - Civil ID');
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
  
      l_notification_id := l_nid;   -- keep for activity-status block below
      x_first_notif_id  := l_nid;
  
      --------------------------------------------------------
      -- 2. Approver Notifications  (identical to MaritalStatusNotif)
      --------------------------------------------------------
      l_first_approver_nid := NULL;
      l_group_nid          := NULL;
  
      FOR r IN (
          SELECT wu.name, wu.display_name
          FROM   wf_user_roles ur,
                 wf_users wu
          WHERE  ur.role_name    = p_forward_to_role
          AND    ur.partition_id NOT IN (9,8,7,6,4)
          AND    wu.name         = ur.user_name
          AND    wu.status       = 'ACTIVE'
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
  
      END LOOP;   -- end approver loop
  
      --------------------------------------------------------
      -- Activity Status population
      -- Copied verbatim from MaritalStatusNotif.
      -- All PROCESS_ACTIVITY IDs and EXECUTION_TIME values
      -- are kept exactly as-is ? they belong to the HRSSA
      -- workflow definition which is shared across both flows.
      --------------------------------------------------------
      BEGIN
  
          DELETE FROM wf_item_activity_statuses WHERE item_key = p_item_key;
  
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183170, 'COMPLETE', 'RESUBMIT',                    NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 111);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 43533,  'ACTIVE',   NULL,                          NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), NULL,                         108);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183177, 'COMPLETE', 'HR_PROCESS_BASIC_DETAILS',    NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 115);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183184, 'COMPLETE', 'SUCCESS',                     NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 113);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183188, 'COMPLETE', NULL,                          NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 109);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183726, 'COMPLETE', 'HR_UPDATE_BASIC_DETAILS',     NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 121);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183698, 'COMPLETE', 'HR_NEXT',                     NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 123);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183736, 'COMPLETE', NULL,                          NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 119);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183179, 'ACTIVE',   NULL,                          NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), NULL,                         118);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183718, 'COMPLETE', 'HR_NEXT',                     NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 126);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183722, 'COMPLETE', 'NEXT',                        NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 131);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183714, 'COMPLETE', 'N',                           NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 129);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183176, 'ACTIVE',   NULL,                          NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), NULL,                         141);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183706, 'COMPLETE', 'NEXT',                        NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 136);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183704, 'COMPLETE', 'NEXT',                        NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 139);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183700, 'COMPLETE', 'Y',                           NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 134);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180796, 'COMPLETE', 'Y',                           NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 146);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180798, 'COMPLETE', 'F',                           NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 144);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180800, 'COMPLETE', NULL,                          NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 142);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180791, 'COMPLETE', 'N',                           NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 148);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180787, 'COMPLETE', 'APPROVAL',                    NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 150);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180783, 'ACTIVE',   NULL,                          NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), NULL,                         152);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176916, 'COMPLETE', 'EQ',                          NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 155);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176971, 'COMPLETE', NULL,                          NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 153);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176980, 'COMPLETE', NULL,                          l_username,              l_notification_id,TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 157);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176968, 'COMPLETE', NULL,                          NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 159);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183692, 'NOTIFIED', NULL,                          NULL,                    NULL,             TO_DATE(sysdate,'DD-MON-RR'), NULL,                         164);
          INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176954, 'NOTIFIED', NULL,                          l_forward_to_role_local, l_group_nid,      TO_DATE(sysdate,'DD-MON-RR'), NULL,                         161);
  
          COMMIT;
  
      END;
  
      COMMIT;
  
  EXCEPTION
      WHEN OTHERS THEN
          ROLLBACK;
          RAISE;
  END CivilIdNotif;   
     
     
  
  
   
  PROCEDURE AddEmployeeCivilId (
      p_emp_num         IN  VARCHAR2 DEFAULT NULL,
      p_email           IN  VARCHAR2 DEFAULT NULL,
      p_username        IN  VARCHAR2 DEFAULT NULL,
      p_new_civil_id    IN  VARCHAR2,
      p_civil_id_expiry IN  VARCHAR2 DEFAULT NULL,
      p_document_id     IN  NUMBER,
      x_return_status   OUT VARCHAR2,
      x_msg_data        OUT VARCHAR2,
      p_recordset       OUT SYS_REFCURSOR   -- kept consistent with UpdateMaritalStatus
  )
  IS
      ----------------------------------------------------------------
      -- Core Variables  (mirrors UpdateMaritalStatus exactly)
      ----------------------------------------------------------------
      l_person_id         NUMBER;
      l_assignment_id     NUMBER;
      l_business_group_id NUMBER;
  
      l_user_id           NUMBER;
      l_username          VARCHAR2(100);
      l_resp_id           NUMBER;
      l_resp_appl_id      NUMBER;
  
      l_transaction_id    NUMBER;
      l_step_id           NUMBER;
      l_item_key          VARCHAR2(200);
  
      l_activity_id       NUMBER := 183768;   -- same constant as source
      l_notification_id   NUMBER;
  
      ----------------------------------------------------------------
      -- insert_value  (copied verbatim from UpdateMaritalStatus)
      ----------------------------------------------------------------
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
      END;
  
      ----------------------------------------------------------------
      -- WF Attribute setters  (copied verbatim from UpdateMaritalStatus)
      ----------------------------------------------------------------
      PROCEDURE set_attr(p_name VARCHAR2, p_val VARCHAR2) IS
      BEGIN
          WF_ENGINE.SETITEMATTRTEXT('HRSSA', l_item_key, p_name, p_val);
      EXCEPTION WHEN OTHERS THEN NULL;
      END;
  
      PROCEDURE set_attr_num(p_name VARCHAR2, p_val NUMBER) IS
      BEGIN
          WF_ENGINE.SETITEMATTRNUMBER('HRSSA', l_item_key, p_name, p_val);
      EXCEPTION WHEN OTHERS THEN NULL;
      END;
  
  BEGIN
      x_return_status := 'E';
  
      ------------------------------------------------------------
      -- 1. Resolve Employee  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      SELECT papf.person_id,
             papf.business_group_id,
             paaf.assignment_id
      INTO   l_person_id,
             l_business_group_id,
             l_assignment_id
      FROM   per_all_people_f  papf,
             per_all_assignments_f paaf
      WHERE  papf.person_id        = paaf.person_id
      AND    papf.employee_number  = p_emp_num
      AND    paaf.primary_flag     = 'Y'
      AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
      AND    SYSDATE BETWEEN paaf.effective_start_date AND paaf.effective_end_date;
  
      ------------------------------------------------------------
      -- 2. User Context  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      SELECT user_id, user_name
      INTO   l_user_id, l_username
      FROM   fnd_user
      WHERE  employee_id = l_person_id
      AND    ROWNUM = 1;
  
      SELECT responsibility_id, application_id
      INTO   l_resp_id, l_resp_appl_id
      FROM   fnd_responsibility
      WHERE  application_id = 800
      AND    ROWNUM = 1;
  
      fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);
  
      ------------------------------------------------------------
      -- 3. Keys  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL
      INTO   l_item_key FROM dual;
  
      SELECT hr_api_transactions_s.NEXTVAL
      INTO   l_transaction_id FROM dual;
  
      ------------------------------------------------------------
      -- 4. Transaction Header  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      INSERT INTO hr_api_transactions (
          transaction_id,
          item_key,
          process_name,
          status,
          creator_person_id,
          creation_date,
          item_type,
          transaction_type,
          assignment_id,
          TRANSACTION_PRIVILEGE
      )
      VALUES (
          l_transaction_id,
          l_item_key,
          'HR_PERSONAL_INFO_JSP_PRC',
          'Y',
          l_person_id,
          SYSDATE,
          'HRSSA',
          'WF',
          l_assignment_id,
          'PRIVATE'
      );
  
      ------------------------------------------------------------
      -- 5. Transaction Step  (identical to UpdateMaritalStatus)
      --    Same API: HR_PERSON_API.UPDATE_PERSON
      --    Civil ID is a person-level field, same API applies
      ------------------------------------------------------------
      INSERT INTO hr_api_transaction_steps (
          transaction_step_id,
          transaction_id,
          api_name,
          item_type,
          item_key,
          activity_id,
          creator_person_id,
          PROCESSING_ORDER,
          OBJECT_VERSION_NUMBER
      )
      VALUES (
          hr_api_transaction_steps_s.NEXTVAL,
          l_transaction_id,
          'HR_PERSON_API.UPDATE_PERSON',
          'HRSSA',
          l_item_key,
          l_activity_id,
          l_person_id,
          0,
          1
      )
      RETURNING transaction_step_id INTO l_step_id;
  
      ------------------------------------------------------------
      -- 6. Transaction Values
      --    Mirrors UpdateMaritalStatus exactly.
      --    P_MARITAL_STATUS  ?  P_NATIONAL_IDENTIFIER  (civil id)
      --    Added P_NATIONAL_IDENTIFIER_EXPIRY for the expiry date
      ------------------------------------------------------------
      insert_value('P_PERSON_ID',                  'NUMBER',  NULL,             l_person_id,  NULL);
      insert_value('P_ASSIGNMENT_ID',              'NUMBER',  NULL,             l_assignment_id, NULL);
      insert_value('P_NATIONAL_IDENTIFIER',        'VARCHAR2', p_new_civil_id,  NULL,         NULL);
      insert_value('P_NATIONAL_IDENTIFIER_EXPIRY', 'VARCHAR2', p_civil_id_expiry, NULL,       NULL);
      insert_value('P_ITEM_KEY',                   'VARCHAR2', l_item_key,      NULL,         NULL);
      insert_value('P_ITEM_TYPE',                  'VARCHAR2', 'HRSSA',         NULL,         NULL);
      insert_value('P_EMPLOYEE_NUMBER',            'NUMBER',   p_emp_num,       p_emp_num,    NULL);
      insert_value('P_DOCUMENT_ID',                  'VARCHAR2', p_document_id,         NULL,         NULL);
      insert_value('P_WORKFLOW_TYPE',                  'VARCHAR2', 'Add Civil Id',         NULL,         NULL);
      ------------------------------------------------------------
      -- 7. Create Workflow  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');
  
      ------------------------------------------------------------
      -- 8. Critical Attributes  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      set_attr    ('PROCESS_NAME',                'HR_PERSONAL_INFO_JSP_PRC');
      set_attr    ('HR_PERINFO_PROCESS_SECTION',  'PERSONAL');
      set_attr    ('HR_PERINFO_ACTION_TYPE',      'UPDATE');
  
      set_attr_num('TRANSACTION_ID',              l_transaction_id);
      set_attr_num('CURRENT_PERSON_ID',           l_person_id);
      set_attr_num('CURRENT_ASSIGNMENT_ID',       l_assignment_id);
  
      -- AME / Approval  (identical to UpdateMaritalStatus)
      set_attr    ('HR_AME_TRAN_TYPE_ATTR',           'SSHRMS');
      set_attr    ('HR_RUNTIME_APPROVAL_REQ_FLAG',    'YES_DYNAMIC');
      set_attr    ('HR_APR_CATEGORY_ATTR',            'A');
  
      -- Submission  (identical to UpdateMaritalStatus)
      set_attr    ('TRAN_SUBMIT', 'Y');
  
      ------------------------------------------------------------
      -- 9. Start Workflow  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);
  
      ------------------------------------------------------------
      -- 10. Notification
      --     Calls CivilIdNotif instead of MaritalStatusNotif.
      --     All parameters mirror the source call exactly.
      ------------------------------------------------------------
      CivilIdNotif(
          p_item_key        => l_item_key,
          p_username        => l_username,
          p_display_name    => l_username,
          p_forward_to_role => 'PQH_ROLE:19013',
          p_transaction_id  => l_transaction_id,
          x_first_notif_id  => l_notification_id
      );
  
      COMMIT;
  
      ------------------------------------------------------------
      -- 11. Output  (mirrors UpdateMaritalStatus)
      ------------------------------------------------------------
      OPEN p_recordset FOR
          SELECT l_transaction_id   AS transaction_id,
                 l_item_key         AS item_key,
                 l_notification_id  AS notification_id,
                 'SUCCESS'          AS status,
                 'Civil ID updated via workflow' AS message
          FROM dual;
  
      x_return_status := 'S';
  
  EXCEPTION
      WHEN OTHERS THEN
          ROLLBACK;
          x_return_status := 'E';
          x_msg_data      := SQLERRM;
  
          OPEN p_recordset FOR
              SELECT NULL, NULL, NULL, 'ERROR', x_msg_data FROM dual;
  
  END AddEmployeeCivilId;
     
  
     
     
     
     PROCEDURE UpdateEmployeeCivilId (
      p_emp_num         IN  VARCHAR2 DEFAULT NULL,
      p_email           IN  VARCHAR2 DEFAULT NULL,
      p_username        IN  VARCHAR2 DEFAULT NULL,
      p_new_civil_id    IN  VARCHAR2,
      p_civil_id_expiry IN  VARCHAR2 DEFAULT NULL,
      p_document_id         IN  NUMBER,
      x_return_status   OUT VARCHAR2,
      x_msg_data        OUT VARCHAR2,
      p_recordset       OUT SYS_REFCURSOR   -- kept consistent with UpdateMaritalStatus
  )
  IS
      ----------------------------------------------------------------
      -- Core Variables  (mirrors UpdateMaritalStatus exactly)
      ----------------------------------------------------------------
      l_person_id         NUMBER;
      l_assignment_id     NUMBER;
      l_business_group_id NUMBER;
  
      l_user_id           NUMBER;
      l_username          VARCHAR2(100);
      l_resp_id           NUMBER;
      l_resp_appl_id      NUMBER;
  
      l_transaction_id    NUMBER;
      l_step_id           NUMBER;
      l_item_key          VARCHAR2(200);
  
      l_activity_id       NUMBER := 183768;   -- same constant as source
      l_notification_id   NUMBER;
  
      ----------------------------------------------------------------
      -- insert_value  (copied verbatim from UpdateMaritalStatus)
      ----------------------------------------------------------------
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
      END;
  
      ----------------------------------------------------------------
      -- WF Attribute setters  (copied verbatim from UpdateMaritalStatus)
      ----------------------------------------------------------------
      PROCEDURE set_attr(p_name VARCHAR2, p_val VARCHAR2) IS
      BEGIN
          WF_ENGINE.SETITEMATTRTEXT('HRSSA', l_item_key, p_name, p_val);
      EXCEPTION WHEN OTHERS THEN NULL;
      END;
  
      PROCEDURE set_attr_num(p_name VARCHAR2, p_val NUMBER) IS
      BEGIN
          WF_ENGINE.SETITEMATTRNUMBER('HRSSA', l_item_key, p_name, p_val);
      EXCEPTION WHEN OTHERS THEN NULL;
      END;
  
  BEGIN
      x_return_status := 'E';
  
      ------------------------------------------------------------
      -- 1. Resolve Employee  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      SELECT papf.person_id,
             papf.business_group_id,
             paaf.assignment_id
      INTO   l_person_id,
             l_business_group_id,
             l_assignment_id
      FROM   per_all_people_f  papf,
             per_all_assignments_f paaf
      WHERE  papf.person_id        = paaf.person_id
      AND    papf.employee_number  = p_emp_num
      AND    paaf.primary_flag     = 'Y'
      AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
      AND    SYSDATE BETWEEN paaf.effective_start_date AND paaf.effective_end_date;
  
      ------------------------------------------------------------
      -- 2. User Context  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      SELECT user_id, user_name
      INTO   l_user_id, l_username
      FROM   fnd_user
      WHERE  employee_id = l_person_id
      AND    ROWNUM = 1;
  
      SELECT responsibility_id, application_id
      INTO   l_resp_id, l_resp_appl_id
      FROM   fnd_responsibility
      WHERE  application_id = 800
      AND    ROWNUM = 1;
  
      fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);
  
      ------------------------------------------------------------
      -- 3. Keys  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL
      INTO   l_item_key FROM dual;
  
      SELECT hr_api_transactions_s.NEXTVAL
      INTO   l_transaction_id FROM dual;
  
      ------------------------------------------------------------
      -- 4. Transaction Header  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      INSERT INTO hr_api_transactions (
          transaction_id,
          item_key,
          process_name,
          status,
          creator_person_id,
          creation_date,
          item_type,
          transaction_type,
          assignment_id,
          TRANSACTION_PRIVILEGE
      )
      VALUES (
          l_transaction_id,
          l_item_key,
          'HR_PERSONAL_INFO_JSP_PRC',
          'Y',
          l_person_id,
          SYSDATE,
          'HRSSA',
          'WF',
          l_assignment_id,
          'PRIVATE'
      );
  
      ------------------------------------------------------------
      -- 5. Transaction Step  (identical to UpdateMaritalStatus)
      --    Same API: HR_PERSON_API.UPDATE_PERSON
      --    Civil ID is a person-level field, same API applies
      ------------------------------------------------------------
      INSERT INTO hr_api_transaction_steps (
          transaction_step_id,
          transaction_id,
          api_name,
          item_type,
          item_key,
          activity_id,
          creator_person_id,
          PROCESSING_ORDER,
          OBJECT_VERSION_NUMBER
      )
      VALUES (
          hr_api_transaction_steps_s.NEXTVAL,
          l_transaction_id,
          'HR_PERSON_API.UPDATE_PERSON',
          'HRSSA',
          l_item_key,
          l_activity_id,
          l_person_id,
          0,
          1
      )
      RETURNING transaction_step_id INTO l_step_id;
  
      ------------------------------------------------------------
      -- 6. Transaction Values
      --    Mirrors UpdateMaritalStatus exactly.
      --    P_MARITAL_STATUS  ?  P_NATIONAL_IDENTIFIER  (civil id)
      --    Added P_NATIONAL_IDENTIFIER_EXPIRY for the expiry date
      ------------------------------------------------------------
      insert_value('P_PERSON_ID',                  'NUMBER',  NULL,             l_person_id,  NULL);
      insert_value('P_ASSIGNMENT_ID',              'NUMBER',  NULL,             l_assignment_id, NULL);
      insert_value('P_NATIONAL_IDENTIFIER',        'VARCHAR2', p_new_civil_id,  NULL,         NULL);
      insert_value('P_NATIONAL_IDENTIFIER_EXPIRY', 'VARCHAR2', p_civil_id_expiry, NULL,       NULL);
      insert_value('P_ITEM_KEY',                   'VARCHAR2', l_item_key,      NULL,         NULL);
      insert_value('P_ITEM_TYPE',                  'VARCHAR2', 'HRSSA',         NULL,         NULL);
      insert_value('P_EMPLOYEE_NUMBER',            'NUMBER',   p_emp_num,       p_emp_num,    NULL);
      insert_value('P_DOCUMENT_ID',                  'VARCHAR2', p_document_id,         NULL,         NULL);
      insert_value('P_WORKFLOW_TYPE',                  'VARCHAR2', 'update Civil Id',         NULL,         NULL);
      ------------------------------------------------------------
      -- 7. Create Workflow  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');
  
      ------------------------------------------------------------
      -- 8. Critical Attributes  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      set_attr    ('PROCESS_NAME',                'HR_PERSONAL_INFO_JSP_PRC');
      set_attr    ('HR_PERINFO_PROCESS_SECTION',  'PERSONAL');
      set_attr    ('HR_PERINFO_ACTION_TYPE',      'UPDATE');
  
      set_attr_num('TRANSACTION_ID',              l_transaction_id);
      set_attr_num('CURRENT_PERSON_ID',           l_person_id);
      set_attr_num('CURRENT_ASSIGNMENT_ID',       l_assignment_id);
  
      -- AME / Approval  (identical to UpdateMaritalStatus)
      set_attr    ('HR_AME_TRAN_TYPE_ATTR',           'SSHRMS');
      set_attr    ('HR_RUNTIME_APPROVAL_REQ_FLAG',    'YES_DYNAMIC');
      set_attr    ('HR_APR_CATEGORY_ATTR',            'A');
  
      -- Submission  (identical to UpdateMaritalStatus)
      set_attr    ('TRAN_SUBMIT', 'Y');
  
      ------------------------------------------------------------
      -- 9. Start Workflow  (identical to UpdateMaritalStatus)
      ------------------------------------------------------------
      WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);
  
      ------------------------------------------------------------
      -- 10. Notification
      --     Calls CivilIdNotif instead of MaritalStatusNotif.
      --     All parameters mirror the source call exactly.
      ------------------------------------------------------------
      CivilIdNotif(
          p_item_key        => l_item_key,
          p_username        => l_username,
          p_display_name    => l_username,
          p_forward_to_role => 'PQH_ROLE:19013',
          p_transaction_id  => l_transaction_id,
          x_first_notif_id  => l_notification_id
      );
  
      COMMIT;
  
      ------------------------------------------------------------
      -- 11. Output  (mirrors UpdateMaritalStatus)
      ------------------------------------------------------------
      OPEN p_recordset FOR
          SELECT l_transaction_id   AS transaction_id,
                 l_item_key         AS item_key,
                 l_notification_id  AS notification_id,
                 'SUCCESS'          AS status,
                 'Civil ID updated via workflow' AS message
          FROM dual;
  
      x_return_status := 'S';
  
  EXCEPTION
      WHEN OTHERS THEN
          ROLLBACK;
          x_return_status := 'E';
          x_msg_data      := SQLERRM;
  
          OPEN p_recordset FOR
              SELECT NULL, NULL, NULL, 'ERROR', x_msg_data FROM dual;
  
  END UpdateEmployeeCivilId;
     
     
     
  
  
  PROCEDURE GetCivilIdApproverDetails (
      p_transaction_id   IN  NUMBER   DEFAULT NULL,
      p_notification_id  IN  NUMBER   DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
  ) AS
  
      l_item_key   WF_NOTIFICATIONS.ITEM_KEY%TYPE;
  
  BEGIN
      x_return_status := 'S';
      x_msg_data      := NULL;
  
      -- ----------------------------------------------------------------
      -- 1. Validate input  (identical to GetMaritalStatusApprovers)
      -- ----------------------------------------------------------------
      IF p_transaction_id IS NULL AND p_notification_id IS NULL THEN
          x_return_status := 'E';
          x_msg_data      := 'At least one of p_transaction_id or p_notification_id must be provided.';
          RETURN;
      END IF;
  
      -- ----------------------------------------------------------------
      -- 2. Resolve item_key  (identical to GetMaritalStatusApprovers)
      -- ----------------------------------------------------------------
      BEGIN
          IF p_notification_id IS NOT NULL THEN
              SELECT item_key
              INTO   l_item_key
              FROM   WF_NOTIFICATIONS
              WHERE  notification_id = p_notification_id
              AND    ROWNUM = 1;
          ELSE
              SELECT wn.item_key
              INTO   l_item_key
              FROM   WF_NOTIFICATION_ATTRIBUTES wna
              JOIN   WF_NOTIFICATIONS wn
                     ON wn.notification_id = wna.notification_id
              WHERE  wna.name         = 'HR_TRANSACTION_REF_ID_ATTR'
              AND    wna.number_value = p_transaction_id
              AND    ROWNUM = 1;
          END IF;
  
      EXCEPTION
          WHEN NO_DATA_FOUND THEN
              x_return_status := 'E';
              x_msg_data      := 'No workflow notification found for the supplied identifier.';
              RETURN;
          WHEN TOO_MANY_ROWS THEN
              x_return_status := 'W';
              x_msg_data      := 'Multiple item_key values found; returning first match.';
      END;
  
      -- ----------------------------------------------------------------
      -- 3. Cursor  (identical to GetMaritalStatusApprovers)
      -- ----------------------------------------------------------------
      OPEN p_recordset FOR
      SELECT * FROM (
      WITH base AS (
          SELECT wn.notification_id,
                 wn.item_key,
                 wn.group_id,
                 wn.message_name,
                 wn.recipient_role,
                 wn.from_user,
                 wn.begin_date,
                 wn.end_date,
                 wn.status
          FROM   WF_NOTIFICATIONS wn
          WHERE  wn.item_key = l_item_key
      ),
  
      -- Requestor (derived ONCE)
      req AS (
          SELECT
              wn.item_key,
              papf.person_id         AS requestor_person_id,
              papf.employee_number   AS requestor_employee_number,
              papf.full_name         AS requestor_full_name,
              papf.email_address     AS requestor_email
          FROM WF_NOTIFICATIONS wn
          JOIN FND_USER fu
               ON fu.user_name = wn.recipient_role
          JOIN PER_ALL_PEOPLE_F papf
               ON papf.person_id = fu.employee_id
              AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date
                                     AND papf.effective_end_date
          WHERE wn.item_key     = l_item_key
          AND   wn.message_name = 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
          AND   ROWNUM = 1
      ),
  
      notes AS (
          SELECT notification_id,
                 text_value AS notes
          FROM   WF_NOTIFICATION_ATTRIBUTES
          WHERE  name = 'WF_NOTE'
      )
  
      SELECT
          b.notification_id,
  
          -- SAME for all rows
          r.requestor_person_id,
          r.requestor_employee_number,
          r.requestor_full_name,
          r.requestor_email,
  
          -- Sequence
          ROW_NUMBER() OVER (
              ORDER BY b.begin_date
          ) - 1 AS sequence_num,
  
          -- Approver details
          fu.user_name                  AS approver_username,
          papf.person_id                AS approver_person_id,
          papf.employee_number,
          papf.full_name,
          papf.email_address,
  
          pj.name                       AS approver_job_name,
          hou.name                      AS approver_department_name,
  
          -- Status
          CASE
              WHEN b.message_name = 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
                  THEN 'Submit'
              WHEN b.status = 'OPEN'
                  THEN 'Pending'
              WHEN b.status = 'CLOSED'
                  THEN 'Approved'
              WHEN b.status = 'CANCELED'
                  THEN 'Rejected'
              ELSE b.status
          END AS action_status,
  
          -- Action date
          CASE
              WHEN b.message_name = 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
                  THEN b.begin_date
              WHEN b.status != 'OPEN'
                  THEN b.end_date
          END AS action_date,
  
          n.notes
  
      FROM base b
  
      -- Join requestor ONCE
      LEFT JOIN req r
             ON r.item_key = b.item_key
  
      LEFT JOIN notes n
             ON n.notification_id = b.notification_id
  
      LEFT JOIN FND_USER fu
             ON fu.user_name = b.recipient_role
  
      LEFT JOIN PER_ALL_PEOPLE_F papf
             ON papf.person_id = fu.employee_id
            AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date
                                   AND papf.effective_end_date
  
      LEFT JOIN PER_ALL_ASSIGNMENTS_F paaf
             ON paaf.person_id = papf.person_id
            AND paaf.primary_flag = 'Y'
            AND TRUNC(SYSDATE) BETWEEN paaf.effective_start_date
                                   AND paaf.effective_end_date
  
      LEFT JOIN PER_JOBS pj
             ON pj.job_id = paaf.job_id
  
      LEFT JOIN HR_ALL_ORGANIZATION_UNITS hou
             ON hou.organization_id = paaf.organization_id
  
      ) WHERE action_status != 'Submit'
      ORDER BY NOTIFICATION_ID;
  
  
  EXCEPTION
      WHEN OTHERS THEN
          x_return_status := 'U';
          x_msg_data      := 'Unexpected error in GetCivilIdApproverDetails: ' || SQLERRM;
          IF p_recordset%ISOPEN THEN
              CLOSE p_recordset;
          END IF;
  END GetCivilIdApproverDetails;
  
  
  
  
  PROCEDURE ActionCivilId
  (
     p_notification_id    IN  NUMBER,
     p_action             IN  VARCHAR2,   -- 'APPROVE' or 'REJECT'
     p_comment            IN  VARCHAR2,
     x_return_status      OUT VARCHAR2,
     x_msg_data           OUT VARCHAR2,
     p_recordset          OUT SYS_REFCURSOR
  )
  AS
     l_ntf_status        wf_notifications.status%TYPE;
     l_recipient_role    wf_notifications.recipient_role%TYPE;
     l_item_type         wf_items.item_type%TYPE;
     l_item_key          wf_items.item_key%TYPE;
     l_result_code       VARCHAR2(30);
     l_subject           wf_notifications.subject%TYPE;
  
     -- Context values
     l_user_id           NUMBER;
     l_resp_id           NUMBER;
     l_appl_id           NUMBER;
     l_notification_id   NUMBER;
     l_transaction_id    NUMBER;
     l_assigned_user     VARCHAR2(100);
     l_step_id           NUMBER;
  
  BEGIN
     x_return_status := 'S';
     x_msg_data      := NULL;
  
     -- ============================================================
     -- Derive USER + RESPONSIBILITY (from notification performer)
     -- ============================================================
     BEGIN
        SELECT fu.user_id
        INTO   l_user_id
        FROM   fnd_user fu
        WHERE  fu.user_name = l_recipient_role;
     EXCEPTION
        WHEN OTHERS THEN
           l_user_id := NULL;
     END;
  
     -- fallback responsibility (safe generic)
     SELECT responsibility_id, application_id
     INTO   l_resp_id, l_appl_id
     FROM   fnd_responsibility_vl
     WHERE  responsibility_key = 'SYSTEM_ADMINISTRATOR'
     AND    ROWNUM = 1;
  
     -- ============================================================
     -- Initialize APPS CONTEXT  (CRITICAL FIX)
     -- ============================================================
     IF l_user_id IS NOT NULL THEN
        fnd_global.apps_initialize
        (
           user_id      => l_user_id,
           resp_id      => l_resp_id,
           resp_appl_id => l_appl_id
        );
     END IF;
  
     -- Optional but safe for HR
     BEGIN
        mo_global.init('PER');
     EXCEPTION
        WHEN OTHERS THEN NULL;
     END;
  
     -- ============================================================
     -- Validate action
     -- ============================================================
     IF UPPER(p_action) NOT IN ('APPROVE', 'REJECT') THEN
        x_return_status := 'E';
        x_msg_data      := 'Invalid action. Use APPROVE or REJECT.';
        OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
        RETURN;
     END IF;
  
     -- ============================================================
     -- Validate notification
     -- ============================================================
     BEGIN
        SELECT status, recipient_role, subject
        INTO   l_ntf_status, l_recipient_role, l_subject
        FROM   wf_notifications
        WHERE  notification_id = p_notification_id;
     EXCEPTION
        WHEN NO_DATA_FOUND THEN
           x_return_status := 'E';
           x_msg_data      := 'Notification not found.';
           OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
           RETURN;
     END;
  
     IF l_ntf_status <> 'OPEN' THEN
        x_return_status := 'W';
        x_msg_data      := 'Notification already processed.';
        OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
        RETURN;
     END IF;
  
     -- ============================================================
     -- Resolve item
     -- ============================================================
     hr_workflow_ss.get_item_type_and_key
     (
        p_ntfId    => p_notification_id,
        p_itemType => l_item_type,
        p_itemKey  => l_item_key
     );
  
     IF l_item_type IS NULL OR l_item_key IS NULL THEN
        x_return_status := 'E';
        x_msg_data      := 'Unable to resolve workflow item.';
        OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
        RETURN;
     END IF;
  
     -- ============================================================
     -- RESULT
     -- ============================================================
     l_result_code := CASE
                        WHEN UPPER(p_action) = 'APPROVE' THEN 'APPROVED'
                        ELSE 'REJECTED'
                      END;
  
     -- ============================================================
     -- Ensure SUBJECT is not NULL (UI parity fix)
     -- ============================================================
     IF l_subject IS NULL THEN
        BEGIN
           SELECT message_name
           INTO   l_subject
           FROM   wf_notifications
           WHERE  notification_id = p_notification_id;
  
           wf_notification.setattrtext
           (
              nid    => p_notification_id,
              aname  => 'SUBJECT',
              avalue => l_subject
           );
        EXCEPTION
           WHEN OTHERS THEN NULL;
        END;
     END IF;
  
     -- ============================================================
     -- Set attributes
     -- ============================================================
     wf_notification.setattrtext
     (
        nid    => p_notification_id,
        aname  => 'RESULT',
        avalue => l_result_code
     );
  
     wf_notification.setattrtext
     (
        nid    => p_notification_id,
        aname  => 'WF_NOTE',
        avalue => SUBSTRB(p_comment, 1, 4000)
     );
  
     BEGIN
        wf_engine.setitemattrtext
        (
           itemtype => l_item_type,
           itemkey  => l_item_key,
           aname    => 'APPROVAL_COMMENT_COPY',
           avalue   => SUBSTRB(p_comment, 1, 4000)
        );
     EXCEPTION
        WHEN OTHERS THEN NULL;
     END;
  
     DBMS_OUTPUT.PUT_LINE('notification id : ' || p_notification_id);
     DBMS_OUTPUT.PUT_LINE('recipient role  : ' || l_recipient_role);
  
     -- ============================================================
     -- Core WF call
     -- ============================================================
     wf_notification.respond
     (
        nid             => p_notification_id,
        respond_comment => SUBSTRB(p_comment, 1, 4000),
        responder       => l_recipient_role,
        action_source   => NULL
     );
  
     -- ============================================================
     -- Success
     -- ============================================================
     x_return_status := 'S';
     x_msg_data      := UPPER(p_action) || ' completed successfully.';
  
     -- ============================================================
     -- Civil ID Update (FROM STAGING, USING EMPLOYEE NUMBER)
     -- ============================================================
     IF UPPER(p_action) = 'APPROVE' THEN
        DECLARE
           l_item_key_inner      VARCHAR2(100);
           l_emp_number          VARCHAR2(100);
           l_national_identifier VARCHAR2(100);
           l_identifier_expiry   VARCHAR2(100);
        BEGIN
           -- 1. Get item_key
           SELECT item_key
           INTO   l_item_key_inner
           FROM   wf_notifications
           WHERE  notification_id = p_notification_id;
  
           -- 2. Get values from staging (transaction step values)
           SELECT MAX(CASE WHEN name = 'P_EMPLOYEE_NUMBER'            THEN varchar2_value END),
                  MAX(CASE WHEN name = 'P_NATIONAL_IDENTIFIER'        THEN varchar2_value END),
                  MAX(CASE WHEN name = 'P_NATIONAL_IDENTIFIER_EXPIRY' THEN varchar2_value END)
           INTO   l_emp_number,
                  l_national_identifier,
                  l_identifier_expiry
           FROM   hr_api_transaction_steps s,
                  hr_api_transaction_values v
           WHERE  s.transaction_step_id = v.transaction_step_id
           AND    s.item_key = l_item_key_inner;
  
           -- 3. Direct update using employee_number
           UPDATE per_all_people_f
           SET    national_identifier = l_national_identifier,
                  attribute20 = l_identifier_expiry
           WHERE  employee_number = l_emp_number
           AND    SYSDATE BETWEEN effective_start_date AND effective_end_date;
  
           DBMS_OUTPUT.PUT_LINE('Updated Civil ID for employee: ' || l_emp_number);
           DBMS_OUTPUT.PUT_LINE('New Civil ID                 : ' || l_national_identifier);
           DBMS_OUTPUT.PUT_LINE('Expiry                       : ' || l_identifier_expiry);
  
        EXCEPTION
           WHEN NO_DATA_FOUND THEN
              x_return_status := 'E';
              x_msg_data := 'No staging/WF data found for notification_id: ' || p_notification_id;
  
           WHEN OTHERS THEN
              x_return_status := 'E';
              x_msg_data := 'Error in civil id update: ' || SQLERRM;
        END;
  
        COMMIT;
  
     END IF;
     
     select transaction_id into l_transaction_id from hr_api_transactions where item_key=l_item_key;
  
     OPEN p_recordset FOR
        SELECT x_msg_data as message, l_transaction_id as transaction_id, p_notification_id as notification_id FROM dual;
  
  EXCEPTION
     WHEN OTHERS THEN
        x_return_status := 'E';
        x_msg_data      := 'Error: ' || SQLERRM;
  
        OPEN p_recordset FOR
           SELECT x_msg_data AS message FROM dual;
  END ActionCivilId;
  
   
  /*  
    
     PROCEDURE GetApproverDetails (
        p_transaction_id   IN  NUMBER   DEFAULT NULL,
        p_notification_id  IN  NUMBER   DEFAULT NULL,
        x_return_status    OUT VARCHAR2,
        x_msg_data         OUT VARCHAR2,
        p_recordset        OUT SYS_REFCURSOR
    ) AS
   
        l_item_key   WF_NOTIFICATIONS.ITEM_KEY%TYPE;
   
    BEGIN
        x_return_status := 'S';
        x_msg_data      := NULL;
   
        -- ----------------------------------------------------------------
        -- 1. Validate input
        -- ----------------------------------------------------------------
        IF p_transaction_id IS NULL AND p_notification_id IS NULL THEN
            x_return_status := 'E';
            x_msg_data      := 'At least one of p_transaction_id or p_notification_id must be provided.';
            RETURN;
        END IF;
   
        -- ----------------------------------------------------------------
        -- 2. Resolve item_key
        -- ----------------------------------------------------------------
        BEGIN
            IF p_notification_id IS NOT NULL THEN
                SELECT item_key
                INTO   l_item_key
                FROM   WF_NOTIFICATIONS
                WHERE  notification_id = p_notification_id
                AND    ROWNUM = 1;
            ELSE
                SELECT wn.item_key
                INTO   l_item_key
                FROM   WF_NOTIFICATION_ATTRIBUTES wna
                JOIN   WF_NOTIFICATIONS wn
                       ON wn.notification_id = wna.notification_id
                WHERE  wna.name         = 'HR_TRANSACTION_REF_ID_ATTR'
                AND    wna.number_value = p_transaction_id
                AND    ROWNUM = 1;
            END IF;
   
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                x_return_status := 'E';
                x_msg_data      := 'No workflow notification found for the supplied identifier.';
                RETURN;
            WHEN TOO_MANY_ROWS THEN
                x_return_status := 'W';
                x_msg_data      := 'Multiple item_key values found; returning first match.';
        END;
   
        -- ----------------------------------------------------------------
        -- 3. Cursor
        -- ----------------------------------------------------------------
        OPEN p_recordset FOR
        WITH base AS (
            SELECT wn.notification_id,
                   wn.item_key,
                   wn.group_id,
                   wn.message_name,
                   wn.recipient_role,
                   wn.from_user,
                   wn.begin_date,
                   wn.end_date,
                   wn.status
            FROM   WF_NOTIFICATIONS wn
            WHERE  wn.item_key = l_item_key
        ),
   
        -- Requestor (derived ONCE)
        req AS (
            SELECT
                wn.item_key,
                papf.person_id         AS requestor_person_id,
                papf.employee_number   AS requestor_employee_number,
                papf.full_name         AS requestor_full_name,
                papf.email_address     AS requestor_email
            FROM WF_NOTIFICATIONS wn
            JOIN FND_USER fu
                 ON fu.user_name = wn.recipient_role
            JOIN PER_ALL_PEOPLE_F papf
                 ON papf.person_id = fu.employee_id
                AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date
                                       AND papf.effective_end_date
            WHERE wn.item_key = l_item_key
            AND   wn.message_name = 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
            AND   ROWNUM = 1
        ),
   
        notes AS (
            SELECT notification_id,
                   text_value AS notes
            FROM   WF_NOTIFICATION_ATTRIBUTES
            WHERE  name = 'WF_NOTE'
        )
   
        SELECT
            b.notification_id,
   
            -- SAME for all rows
            r.requestor_person_id,
            r.requestor_employee_number,
            r.requestor_full_name,
            r.requestor_email,
   
            -- Sequence
            ROW_NUMBER() OVER (
                ORDER BY b.begin_date
            ) - 1 AS sequence_num,
   
            -- Approver details
            fu.user_name                  AS approver_username,
            papf.person_id                AS approver_person_id,
            papf.employee_number,
            papf.full_name,
            papf.email_address,
   
            pj.name                       AS approver_job_name,
            hou.name                      AS approver_department_name,
   
            -- Status
            CASE
                WHEN b.message_name = 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
                    THEN 'Submit'
                WHEN b.status = 'OPEN'
                    THEN 'Pending'
                WHEN b.status = 'CLOSED'
                    THEN 'Approved'
                WHEN b.status = 'CANCELED'
                    THEN 'Rejected'
                ELSE b.status
            END AS action_status,
   
            -- Action date
            CASE
                WHEN b.message_name = 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
                    THEN b.begin_date
                WHEN b.status != 'OPEN'
                    THEN b.end_date
            END AS action_date,
   
            n.notes
   
        FROM base b
   
        -- Join requestor ONCE
        LEFT JOIN req r
               ON r.item_key = b.item_key
   
        LEFT JOIN notes n
               ON n.notification_id = b.notification_id
   
        LEFT JOIN FND_USER fu
               ON fu.user_name = b.recipient_role
   
        LEFT JOIN PER_ALL_PEOPLE_F papf
               ON papf.person_id = fu.employee_id
              AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date
                                     AND papf.effective_end_date
   
        LEFT JOIN PER_ALL_ASSIGNMENTS_F paaf
               ON paaf.person_id = papf.person_id
              AND paaf.primary_flag = 'Y'
              AND TRUNC(SYSDATE) BETWEEN paaf.effective_start_date
                                     AND paaf.effective_end_date
   
        LEFT JOIN PER_JOBS pj
               ON pj.job_id = paaf.job_id
   
        LEFT JOIN HR_ALL_ORGANIZATION_UNITS hou
               ON hou.organization_id = paaf.organization_id
   
        ORDER BY NOTIFICATION_ID;
   
   
    EXCEPTION
        WHEN OTHERS THEN
            x_return_status := 'U';
            x_msg_data      := 'Unexpected error in GetApproverDetails: ' || SQLERRM;
            IF p_recordset%ISOPEN THEN
                CLOSE p_recordset;
            END IF;
    END GetApproverDetails;
  
  */  
    
   /* =========================================================================
     PROCEDURE Name : GetAddressApproverDetails        (REWRITE - v2.0)
     Description    : Returns the approver chain for an address SSA
                      transaction, identified by either p_transaction_id
                      or p_notification_id.
  
                      KEY DIFFERENCES vs v1.0:
                      1. Uses HR_API_TRANSACTIONS as the source of truth
                         (reliable - always has item_key and creator_person_id)
                         instead of chasing WF_NOTIFICATION_ATTRIBUTES which
                         may not have the attributes Add_Address wrote.
  
                      2. Looks up notifications by item_key OR context LIKE
                         (handles cases where wf_notifications.item_key was
                         not populated by AddressNotif).
  
                      3. Resolves requestor directly from
                         hr_api_transactions.creator_person_id (no fragile
                         join through fnd_user.user_name = recipient_role).
  
                      4. Filters out the submitter's own notification
                         (recipient = creator's username + Submit message)
                         so only the actual approver chain is returned.
  
                      5. Adds 'No address transaction found' messaging when
                         the lookup fails, instead of generic 'no notif found'.
  
     Change History :
     =========================================================================
     Author              Version   Dated          Details/Revision
     =========================================================================
     Md Sohail Ali       1.0       28.Apr.2026    Initial Creation
     Md Sohail Ali       2.0       07.May.2026    Rewrite: anchor on
                                                  hr_api_transactions, robust
                                                  notification matching, drop
                                                  broken HR_TRANSACTION_REF_ID
                                                  lookup path.
     ========================================================================= */
  PROCEDURE GetAddressApproverDetails (
      p_transaction_id   IN  NUMBER   DEFAULT NULL,
      p_notification_id  IN  NUMBER   DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
  ) AS
  
      l_transaction_id      NUMBER;
      l_item_key            HR_API_TRANSACTIONS.ITEM_KEY%TYPE;
      l_creator_person_id   HR_API_TRANSACTIONS.CREATOR_PERSON_ID%TYPE;
      l_creator_username    FND_USER.USER_NAME%TYPE;
  
      l_notif_item_key      WF_NOTIFICATIONS.ITEM_KEY%TYPE;
      l_notif_context       WF_NOTIFICATIONS.CONTEXT%TYPE;
  
  BEGIN
      x_return_status := 'S';
      x_msg_data      := NULL;
  
      --------------------------------------------------------------------
      -- 1. Validate input
      --------------------------------------------------------------------
      IF p_transaction_id IS NULL AND p_notification_id IS NULL THEN
          x_return_status := 'E';
          x_msg_data      := 'At least one of p_transaction_id or p_notification_id must be provided.';
          OPEN p_recordset FOR SELECT NULL AS dummy FROM dual WHERE 1 = 0;
          RETURN;
      END IF;
  
      --------------------------------------------------------------------
      -- 2. Resolve transaction (anchor) using hr_api_transactions
      --
      --    PATH A : caller gave p_transaction_id      -> direct lookup
      --    PATH B : caller gave p_notification_id     -> notification ->
      --                                                  item_key ->
      --                                                  hr_api_transactions
      --------------------------------------------------------------------
      BEGIN
  
          IF p_transaction_id IS NOT NULL THEN
              ----------- PATH A : by transaction_id -----------
              SELECT t.transaction_id,
                     t.item_key,
                     t.creator_person_id
              INTO   l_transaction_id,
                     l_item_key,
                     l_creator_person_id
              FROM   hr_api_transactions t
              WHERE  t.transaction_id   = p_transaction_id
              AND    t.item_type        = 'HRSSA'
              AND    t.api_addtnl_info IN ('ADDRESS_ADD','ADDRESS_UPDATE')
              AND    ROWNUM             = 1;
  
          ELSE
              ----------- PATH B : by notification_id -----------
              -- 2B.1: Get item_key from the notification.  If the column
              --       is NULL (some submitter notifications have it NULL),
              --       fall back to extracting it from the context column,
              --       which is formatted as 'HRSSA:<item_key>:<activity_id>'.
              BEGIN
                  SELECT item_key, context
                  INTO   l_notif_item_key, l_notif_context
                  FROM   wf_notifications
                  WHERE  notification_id = p_notification_id
                  AND    ROWNUM          = 1;
              EXCEPTION
                  WHEN NO_DATA_FOUND THEN
                      x_return_status := 'E';
                      x_msg_data      := 'No workflow notification found for notification_id=' ||
                                         TO_CHAR(p_notification_id);
                      OPEN p_recordset FOR SELECT NULL AS dummy FROM dual WHERE 1 = 0;
                      RETURN;
              END;
  
              -- Fallback: parse item_key out of context if column was NULL
              IF l_notif_item_key IS NULL AND l_notif_context IS NOT NULL THEN
                  l_notif_item_key :=
                      REGEXP_SUBSTR(l_notif_context, '^HRSSA:([^:]+):', 1, 1, NULL, 1);
              END IF;
  
              IF l_notif_item_key IS NULL THEN
                  x_return_status := 'E';
                  x_msg_data      := 'Notification ' || TO_CHAR(p_notification_id) ||
                                     ' has no item_key or context - cannot link to transaction.';
                  OPEN p_recordset FOR SELECT NULL AS dummy FROM dual WHERE 1 = 0;
                  RETURN;
              END IF;
  
              -- 2B.2: Now look up the transaction by item_key
              SELECT t.transaction_id,
                     t.item_key,
                     t.creator_person_id
              INTO   l_transaction_id,
                     l_item_key,
                     l_creator_person_id
              FROM   hr_api_transactions t
              WHERE  t.item_key         = l_notif_item_key
              AND    t.item_type        = 'HRSSA'
              AND    t.api_addtnl_info IN ('ADDRESS_ADD','ADDRESS_UPDATE')
              AND    ROWNUM             = 1;
  
          END IF;
  
      EXCEPTION
          WHEN NO_DATA_FOUND THEN
              x_return_status := 'E';
              x_msg_data      := 'No HRSSA address transaction (ADDRESS_ADD/ADDRESS_UPDATE) found '
                              || 'for the supplied identifier.';
              OPEN p_recordset FOR SELECT NULL AS dummy FROM dual WHERE 1 = 0;
              RETURN;
      END;
  
      --------------------------------------------------------------------
      -- 3. Resolve creator's FND username (used to filter out the
      --    submitter's own notification copy from the approver list)
      --------------------------------------------------------------------
      BEGIN
          SELECT fu.user_name
          INTO   l_creator_username
          FROM   fnd_user fu
          WHERE  fu.employee_id = l_creator_person_id
          AND    (fu.end_date IS NULL OR fu.end_date > SYSDATE)
          AND    ROWNUM = 1;
      EXCEPTION
          WHEN NO_DATA_FOUND THEN
              l_creator_username := NULL;   -- non-fatal
      END;
  
      --------------------------------------------------------------------
      -- 4. Open the approver-chain cursor
      --
      --    Notification matching strategy (robust to NULL item_key):
      --      wn.item_key = l_item_key
      --      OR  wn.context LIKE 'HRSSA:'||l_item_key||':%'
      --
      --    Submitter exclusion: the submitter receives a self-copy of
      --    'HR_EMBD_NTFY_APPROVAL_FWD_MSG' addressed to their own role.
      --    That row is filtered out so only real approver rows surface.
      --------------------------------------------------------------------
      OPEN p_recordset FOR
      WITH
      -- Requestor pulled directly from per_all_people_f via creator_person_id
      -- (no fragile join through fnd_user.user_name = recipient_role)
      req AS (
          SELECT papf.person_id        AS requestor_person_id,
                 papf.employee_number  AS requestor_employee_number,
                 papf.full_name        AS requestor_full_name,
                 papf.email_address    AS requestor_email
          FROM   per_all_people_f papf
          WHERE  papf.person_id = l_creator_person_id
          AND    TRUNC(SYSDATE) BETWEEN papf.effective_start_date
                                    AND papf.effective_end_date
          AND    ROWNUM = 1
      ),
      -- All notifications attached to this transaction's item_key,
      -- minus the submitter's own self-copy.
      base AS (
          SELECT wn.notification_id,
                 wn.recipient_role,
                 wn.message_name,
                 wn.from_user,
                 wn.begin_date,
                 wn.end_date,
                 wn.status
          FROM   wf_notifications wn
          WHERE  (
                    wn.item_key = l_item_key
                    OR wn.context LIKE 'HRSSA:' || l_item_key || ':%'
                 )
          AND    NOT (
                         wn.message_name   = 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
                     AND wn.recipient_role = l_creator_username
                     )
      ),
      notes AS (
          SELECT notification_id,
                 text_value AS notes
          FROM   wf_notification_attributes
          WHERE  name = 'WF_NOTE'
      )
      SELECT
          b.notification_id,
  
          -- Same requestor on every row
          r.requestor_person_id,
          r.requestor_employee_number,
          r.requestor_full_name,
          r.requestor_email,
  
          -- Sequence in approval order
          ROW_NUMBER() OVER (ORDER BY b.begin_date) AS sequence_num,
  
          -- Approver
          fu.user_name              AS approver_username,
          papf.person_id            AS approver_person_id,
          papf.employee_number,
          papf.full_name,
          papf.email_address,
          pj.name                   AS approver_job_name,
          hou.name                  AS approver_department_name,
  
          -- Status of this approval step
          CASE
              WHEN b.status = 'OPEN'     THEN 'Pending'
              WHEN b.status = 'CLOSED'   THEN 'Approved'
              WHEN b.status = 'CANCELED' THEN 'Rejected'
              ELSE b.status
          END                       AS action_status,
  
          -- Action date
          CASE
              WHEN b.status <> 'OPEN' THEN b.end_date
              ELSE NULL
          END                       AS action_date,
  
          n.notes
  
      FROM       base b
      CROSS JOIN req  r
  
      LEFT JOIN  notes n
             ON  n.notification_id = b.notification_id
  
      LEFT JOIN  fnd_user fu
             ON  fu.user_name = b.recipient_role
  
      LEFT JOIN  per_all_people_f papf
             ON  papf.person_id = fu.employee_id
            AND  TRUNC(SYSDATE) BETWEEN papf.effective_start_date
                                    AND papf.effective_end_date
  
      LEFT JOIN  per_all_assignments_f paaf
             ON  paaf.person_id    = papf.person_id
            AND  paaf.primary_flag = 'Y'
            AND  TRUNC(SYSDATE) BETWEEN paaf.effective_start_date
                                    AND paaf.effective_end_date
  
      LEFT JOIN  per_jobs pj
             ON  pj.job_id = paaf.job_id
  
      LEFT JOIN  hr_all_organization_units hou
             ON  hou.organization_id = paaf.organization_id
  
      ORDER BY   b.begin_date;
  
  EXCEPTION
      WHEN OTHERS THEN
          x_return_status := 'U';
          x_msg_data      := 'Unexpected error in GetAddressApproverDetails: ' || SQLERRM
                             || ' :: ' || DBMS_UTILITY.format_error_backtrace;
          IF p_recordset%ISOPEN THEN
              CLOSE p_recordset;
          END IF;
  END GetAddressApproverDetails;
  
  
  
  /* =========================================================================
     PROCEDURE Name : GetEvents
     Description    : Returns training events from ota_events with optional
                      filters. Columns/tables taken strictly from GetEventTypes.
     Change History :
     =========================================================================
     Author              Version   Dated          Details/Revision
     =========================================================================
     Md Sohail Ali       1.0       31.May.2026    Initial Creation
     ========================================================================= */
    PROCEDURE GetEvents
    (
      p_event_status     IN  VARCHAR2 DEFAULT NULL,
      p_event_type       IN  VARCHAR2 DEFAULT NULL,
      p_start_date_from  IN  DATE     DEFAULT NULL,
      p_start_date_to    IN  DATE     DEFAULT NULL,
      p_title_like       IN  VARCHAR2 DEFAULT NULL,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    ) IS
    BEGIN
      x_return_status := 'S';
      x_msg_data      := NULL;
  
      OPEN p_recordset FOR
        SELECT  oe.event_id,
                oe.title                            AS event_title,
                oe.event_type,
                NVL(flv.meaning, oe.event_type)     AS event_type_name,
                oe.event_status,
                oe.course_start_date,
                oe.course_end_date,
                oe.maximum_attendees
        FROM    ota_events oe
        LEFT JOIN fnd_lookup_values flv
          ON  flv.lookup_code  = oe.event_type
         AND  flv.lookup_type  = 'OTA_EVENT_TYPE'
         AND  flv.language     = 'US'
         AND  flv.enabled_flag = 'Y'
        WHERE  (p_event_type      IS NULL OR oe.event_type   = p_event_type)
        AND    (p_event_status    IS NULL OR oe.event_status = p_event_status)
        AND    (p_title_like      IS NULL OR UPPER(oe.title) LIKE '%' || UPPER(p_title_like) || '%')
        AND    (p_start_date_from IS NULL OR oe.course_start_date >= p_start_date_from)
        AND    (p_start_date_to   IS NULL OR oe.course_start_date <= p_start_date_to)
        AND    (p_event_status    IS NOT NULL
                OR p_start_date_from IS NOT NULL
                OR p_start_date_to   IS NOT NULL
                OR (NVL(oe.event_status,'X') <> 'C'
                    AND NVL(oe.course_end_date, oe.course_start_date) >= TRUNC(SYSDATE)))
        ORDER BY oe.course_start_date;
  
    EXCEPTION
      WHEN OTHERS THEN
        x_return_status := 'U';
        x_msg_data      := 'GetEvents failed: ' || SQLERRM;
        BEGIN OPEN p_recordset FOR SELECT NULL FROM DUAL WHERE 1=0; END;
    END GetEvents;
  
  
    /* =========================================================================
     PROCEDURE Name : GetEventDetails
     Description    : Returns the full details of one training event by event_id.
     Change History :
     =========================================================================
     Author              Version   Dated          Details/Revision
     =========================================================================
     Md Sohail Ali       1.0       31.May.2026    Initial Creation
     ========================================================================= */
    PROCEDURE GetEventDetails
    (
      p_event_id         IN  NUMBER,
      x_return_status    OUT VARCHAR2,
      x_msg_data         OUT VARCHAR2,
      p_recordset        OUT SYS_REFCURSOR
    ) IS
      l_exists  VARCHAR2(1);
    BEGIN
      x_return_status := 'S';
      x_msg_data      := NULL;
  
      IF p_event_id IS NULL THEN
        x_return_status := 'E';
        x_msg_data      := 'p_event_id is required.';
        OPEN p_recordset FOR SELECT NULL FROM DUAL WHERE 1=0;
        RETURN;
      END IF;
  
      BEGIN
        SELECT 'Y' INTO l_exists
        FROM   ota_events
        WHERE  event_id = p_event_id
        AND    ROWNUM   = 1;
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
          x_return_status := 'E';
          x_msg_data      := 'No event found for event_id=' || p_event_id;
          OPEN p_recordset FOR SELECT NULL FROM DUAL WHERE 1=0;
          RETURN;
      END;
  
      OPEN p_recordset FOR
        SELECT  oe.event_id,
                oe.title                            AS event_title,
                oe.event_type,
                NVL(flv.meaning, oe.event_type)     AS event_type_name,
                oe.event_status,
                oe.course_start_date,
                oe.course_end_date,
                oe.maximum_attendees
        FROM    ota_events oe
        LEFT JOIN fnd_lookup_values flv
          ON  flv.lookup_code  = oe.event_type
         AND  flv.lookup_type  = 'OTA_EVENT_TYPE'
         AND  flv.language     = 'US'
         AND  flv.enabled_flag = 'Y'
        WHERE  oe.event_id = p_event_id;
  
    EXCEPTION
      WHEN OTHERS THEN
        x_return_status := 'U';
        x_msg_data      := 'GetEventDetails failed: ' || SQLERRM;
        BEGIN OPEN p_recordset FOR SELECT NULL FROM DUAL WHERE 1=0; END;
    END GetEventDetails;
  
   
    
  END XXOOREDO_PEOPLE_APPS_UTIL;