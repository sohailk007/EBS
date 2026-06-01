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
            ,CASE
             WHEN ADD_MONTHS(PPF.ORIGINAL_DATE_OF_HIRE,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.ORIGINAL_DATE_OF_HIRE)))*12)
             BETWEEN SYSDATE  AND TRUNC(SYSDATE + p_num_of_days)
             AND ADD_MONTHS(PPF.date_of_birth,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.date_of_birth)))*12)
             BETWEEN SYSDATE  AND TRUNC(SYSDATE + p_num_of_days)
             THEN
               'BIRTHDAY_AND_ANNIVERSARY_DATE'
             
             WHEN ADD_MONTHS(PPF.date_of_birth,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.date_of_birth)))*12)
             BETWEEN SYSDATE  AND TRUNC(SYSDATE + p_num_of_days)
             THEN   
               'BIRTHDAY'
             WHEN ADD_MONTHS(PPF.ORIGINAL_DATE_OF_HIRE,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.ORIGINAL_DATE_OF_HIRE)))*12)
             BETWEEN SYSDATE  AND TRUNC(SYSDATE + p_num_of_days)
             THEN
               'ANNIVERSARY_DATE'
             END AS SPECIAL_DAY
           ,ADD_MONTHS(PPF.date_of_birth,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.date_of_birth)))*12) NEXT_BIRTHDAY
           ,ADD_MONTHS(PPF.original_date_of_hire,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.original_date_of_hire)))*12) NEXT_ANNIVERSARY_DATE            
           
      FROM  per_all_people_f        PPF      
          , per_jobs_tl             PJT     
          , per_all_assignments_f   PAAF 
          , per_images              PIM      
      WHERE 1=1     
      AND PPF.person_id = PAAF.person_id     
      AND PAAF.JOB_ID   = PJT.JOB_ID (+)     
      AND PJT.language  = 'US'    
      AND TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)     
                             AND TRUNC(PAAF.effective_end_date)     
      AND TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date)     
                             AND TRUNC(PPF.effective_end_date)    
      AND (ADD_MONTHS(PPF.date_of_birth,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.date_of_birth)))*12) BETWEEN SYSDATE
                                      AND TRUNC(SYSDATE + p_num_of_days) 
           OR
           ADD_MONTHS(PPF.original_date_of_hire,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.original_date_of_hire)))*12) BETWEEN SYSDATE
                                      AND TRUNC(SYSDATE + p_num_of_days)
          )
      AND PIM.PARENT_ID  = PPF.person_id
      AND PIM.TABLE_NAME = 'PER_PEOPLE_F';
      --and PPF.business_group_id = 21 --UK HRMS: 21     
    ELSE   
      OPEN p_recordset FOR   
      SELECT ppf.employee_number EMPLOYEE_NUMBER
            ,ppf.full_name       EMPLOYEE_NAME
            ,PJT.NAME            JOB_NAME
            ,CASE
             WHEN ADD_MONTHS(PPF.ORIGINAL_DATE_OF_HIRE,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.ORIGINAL_DATE_OF_HIRE)))*12)
             BETWEEN SYSDATE  AND TRUNC(SYSDATE + p_num_of_days)
             AND ADD_MONTHS(PPF.date_of_birth,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.date_of_birth)))*12)
             BETWEEN SYSDATE  AND TRUNC(SYSDATE + p_num_of_days)
             THEN
               'BIRTHDAY_AND_ANNIVERSARY_DATE'
             WHEN ADD_MONTHS(PPF.date_of_birth,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.date_of_birth)))*12)
             BETWEEN SYSDATE  AND TRUNC(SYSDATE + p_num_of_days)
             THEN   
               'BIRTHDAY'
             WHEN ADD_MONTHS(PPF.ORIGINAL_DATE_OF_HIRE,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.ORIGINAL_DATE_OF_HIRE)))*12)
             BETWEEN SYSDATE  AND TRUNC(SYSDATE + p_num_of_days)
             THEN
               'ANNIVERSARY_DATE'
             END AS SPECIAL_DAY
           ,ADD_MONTHS(PPF.date_of_birth,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.date_of_birth)))*12) NEXT_BIRTHDAY
           ,ADD_MONTHS(PPF.original_date_of_hire,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.original_date_of_hire)))*12) NEXT_ANNIVERSARY_DATE
           --,PIM.image profile_picture NOT NEEDED  
      FROM  per_all_people_f        PPF               
          , per_jobs_tl             PJT              
          , per_all_assignments_f   PAAF   
          , per_images              PIM          
      WHERE 1=1              
      AND PPF.person_id = PAAF.person_id              
      AND PAAF.JOB_ID   = PJT.JOB_ID (+)              
      AND PJT.language  = 'US'              
      AND TRUNC(sysdate) BETWEEN TRUNC(PAAF.effective_start_date)              
                             AND TRUNC(PAAF.effective_end_date)              
      AND TRUNC(sysdate) BETWEEN TRUNC(PPF.effective_start_date)              
                             AND TRUNC(PPF.effective_end_date)  
      AND (ADD_MONTHS(PPF.date_of_birth,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.date_of_birth)))*12) BETWEEN SYSDATE
                                      AND TRUNC(SYSDATE + p_num_of_days) 
           OR
           ADD_MONTHS(PPF.original_date_of_hire,((EXTRACT (YEAR FROM SYSDATE)) - (EXTRACT (YEAR FROM ppf.original_date_of_hire)))*12) BETWEEN SYSDATE
                                            AND TRUNC(SYSDATE + p_num_of_days)
          )
      AND PIM.parent_id  = PPF.person_id
      AND PIM.table_name = 'PER_PEOPLE_F'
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
 
 PROCEDURE getLeaveHistory 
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
    FOR SELECT hou.name department_name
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

        SELECT absence_attendance_type_id,
               name,
               ATTRIBUTE1                description,
               absence_category,
               date_effective,
               date_end
        FROM per_absence_attendance_types
        ORDER BY absence_attendance_type_id;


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
  PROCEDURE CreateEventType
  (
    p_business_group_id       IN  NUMBER,
    p_org_id                  IN  NUMBER,
    p_activity_name           IN  VARCHAR2,
    p_activity_type           IN  VARCHAR2,
    p_description             IN  VARCHAR2,
    p_duration                IN  NUMBER,
    p_duration_units          IN  VARCHAR2,
    p_intended_audience       IN  VARCHAR2    DEFAULT NULL,
    p_activity_start_date     IN  DATE        DEFAULT TRUNC(SYSDATE),
    p_activity_end_date       IN  DATE        DEFAULT NULL,
    p_vendor_id               IN  NUMBER      DEFAULT NULL,
    p_maximum_attendees       IN  NUMBER      DEFAULT NULL,
    p_minimum_attendees       IN  NUMBER      DEFAULT NULL,
    p_language_id             IN  NUMBER      DEFAULT NULL,
    p_user_status             IN  VARCHAR2    DEFAULT 'A',
    p_event_title             IN  VARCHAR2,
    p_event_type              IN  VARCHAR2,
    p_event_start_date        IN  DATE,
    p_event_end_date          IN  DATE,
    p_event_status            IN  VARCHAR2    DEFAULT 'P',
    p_location_id             IN  NUMBER      DEFAULT NULL,
    p_trainer_id              IN  NUMBER      DEFAULT NULL,
    p_price_basis             IN  VARCHAR2    DEFAULT NULL,
    p_currency_code           IN  VARCHAR2    DEFAULT NULL,
    p_standard_price          IN  NUMBER      DEFAULT NULL,
    p_max_event_attendees     IN  NUMBER      DEFAULT NULL,
    p_min_event_attendees     IN  NUMBER      DEFAULT NULL,
    p_booking_deadline        IN  DATE        DEFAULT NULL,
    p_enrolment_end_date      IN  DATE        DEFAULT NULL,
    p_wf_initiator_person_id  IN  NUMBER,
    p_wf_approver_person_id   IN  NUMBER,
    p_notification_from_role  IN  VARCHAR2    DEFAULT 'SYSADMIN',
    x_return_status           OUT VARCHAR2,
    x_msg_count               OUT NUMBER,
    x_msg_data                OUT VARCHAR2,
    x_wf_item_key             OUT VARCHAR2
  ) IS
    l_wf_item_key   VARCHAR2(240);
    l_approver_role VARCHAR2(320);
    l_dummy         VARCHAR2(1);
    l_notif_id      NUMBER;
    l_bes_params    WF_PARAMETER_LIST_T := WF_PARAMETER_LIST_T();
  BEGIN
    x_return_status := FND_API.G_RET_STS_SUCCESS;
    x_msg_count     := 0;
    x_msg_data      := NULL;
    FND_MSG_PUB.Initialize;

    -- ============================================================
    -- VALIDATION 1: Mandatory fields
    -- ============================================================
    IF p_activity_name IS NULL THEN
      x_return_status := FND_API.G_RET_STS_ERROR;
      x_msg_data      := 'Activity Name is required.';
      RETURN;
    END IF;

    IF p_event_start_date IS NULL OR p_event_end_date IS NULL THEN
      x_return_status := FND_API.G_RET_STS_ERROR;
      x_msg_data      := 'Event Start and End Dates are required.';
      RETURN;
    END IF;

    IF TRUNC(p_event_end_date) < TRUNC(p_event_start_date) THEN
      x_return_status := FND_API.G_RET_STS_ERROR;
      x_msg_data      := 'Event End Date cannot be before Start Date.';
      RETURN;
    END IF;

    -- ============================================================
    -- VALIDATION 2: Activity Type lookup
    -- ============================================================
    BEGIN
      SELECT 'Y' INTO l_dummy
      FROM   fnd_lookup_values
      WHERE  lookup_type  = 'OTA_TRAINING_EVENT_TYPE'
      AND    lookup_code  = p_activity_type
      AND    enabled_flag = 'Y'
      AND    language     = 'US'
      AND    ROWNUM       = 1;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        x_return_status := FND_API.G_RET_STS_ERROR;
        x_msg_data      := 'Invalid Activity Type: ' || p_activity_type;
        RETURN;
    END;

    -- ============================================================
    -- VALIDATION 3: Duration Units lookup
    -- ============================================================
    BEGIN
      SELECT 'Y' INTO l_dummy
      FROM   fnd_lookup_values
      WHERE  lookup_type  = 'OTA_DURATION_UNITS'
      AND    lookup_code  = p_duration_units
      AND    enabled_flag = 'Y'
      AND    language     = 'US'
      AND    ROWNUM       = 1;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        x_return_status := FND_API.G_RET_STS_ERROR;
        x_msg_data      := 'Invalid Duration Units: ' || p_duration_units ||
                           '. Valid: H=Hours, D=Days, W=Weeks.';
        RETURN;
    END;

    -- ============================================================
    -- VALIDATION 4: No duplicate active activity name
    -- ============================================================
    BEGIN
      SELECT 'Y' INTO l_dummy
      FROM   ota_activity_versions
      WHERE  UPPER(version_name) = UPPER(p_activity_name)   -- FIXED
      AND    (end_date IS NULL OR TRUNC(end_date) >= TRUNC(SYSDATE))
      AND    ROWNUM = 1;
      -- If we get here a duplicate exists
      x_return_status := FND_API.G_RET_STS_ERROR;
      x_msg_data      := 'Activity "' || p_activity_name ||
                         '" already exists in OTA_ACTIVITY_VERSIONS.';
      RETURN;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        NULL;  -- Good - no duplicate
    END;

    -- ============================================================
    -- STEP 2: Build WF item key
    -- ============================================================
    l_wf_item_key := 'OTA_EVT_' ||
                     TO_CHAR(SYSDATE, 'YYYYMMDDHH24MISS') ||
                     '_' || TO_CHAR(FND_GLOBAL.USER_ID);

    -- ============================================================
    -- STEP 3A: Create the WF process
    -- ============================================================
    WF_ENGINE.CreateProcess
    (
      itemtype => c_item_type,
      itemkey  => l_wf_item_key,
      process  => 'OTA_EVENT_APPROVAL'
    );

    -- ============================================================
    -- STEP 3B: Store ALL form data as WF item attributes
    -- ============================================================
    Store_Wf_Attributes
    (
      p_item_type              => c_item_type,
      p_item_key               => l_wf_item_key,
      p_business_group_id      => p_business_group_id,
      p_org_id                 => p_org_id,
      p_activity_name          => p_activity_name,
      p_activity_type          => p_activity_type,
      p_description            => p_description,
      p_duration               => p_duration,
      p_duration_units         => p_duration_units,
      p_intended_audience      => p_intended_audience,
      p_activity_start_date    => p_activity_start_date,
      p_activity_end_date      => p_activity_end_date,
      p_vendor_id              => p_vendor_id,
      p_maximum_attendees      => p_maximum_attendees,
      p_minimum_attendees      => p_minimum_attendees,
      p_language_id            => p_language_id,
      p_user_status            => p_user_status,
      p_event_title            => p_event_title,
      p_event_type             => p_event_type,
      p_event_start_date       => p_event_start_date,
      p_event_end_date         => p_event_end_date,
      p_event_status           => p_event_status,
      p_location_id            => p_location_id,
      p_trainer_id             => p_trainer_id,
      p_price_basis            => p_price_basis,
      p_currency_code          => p_currency_code,
      p_standard_price         => p_standard_price,
      p_max_event_attendees    => p_max_event_attendees,
      p_min_event_attendees    => p_min_event_attendees,
      p_booking_deadline       => p_booking_deadline,
      p_enrolment_end_date     => p_enrolment_end_date,
      p_wf_initiator_person_id => p_wf_initiator_person_id,
      p_wf_approver_person_id  => p_wf_approver_person_id
    );

    WF_ENGINE.SetItemOwner
      (c_item_type, l_wf_item_key,
       Get_Wf_Role(p_wf_initiator_person_id));

    -- ============================================================
    -- STEP 3C: Start WF process
    -- ============================================================
    WF_ENGINE.StartProcess(c_item_type, l_wf_item_key);

    -- ============================================================
    -- STEP 3D: Raise Business Event
    -- ============================================================
    l_bes_params.EXTEND(3);
    l_bes_params(1) := WF_PARAMETER_T('WF_ITEM_KEY',   l_wf_item_key);
    l_bes_params(2) := WF_PARAMETER_T('ACTIVITY_NAME', p_activity_name);
    l_bes_params(3) := WF_PARAMETER_T('INITIATOR_ID',
                       TO_CHAR(p_wf_initiator_person_id));
    WF_EVENT.Raise
    (
      p_event_name => 'oracle.apps.xx.ota.eventtype.submit',
      p_event_key  => l_wf_item_key,
      p_parameters => l_bes_params
    );

    COMMIT;
    x_wf_item_key   := l_wf_item_key;
    x_return_status := FND_API.G_RET_STS_SUCCESS;
    x_msg_data      := 'Request submitted. WF Item Key: ' || l_wf_item_key;
    FND_FILE.PUT_LINE(FND_FILE.LOG,
      'CreateEventType: WF Key=' || l_wf_item_key || ' submitted.');
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      x_return_status := FND_API.G_RET_STS_UNEXP_ERROR;
      x_msg_data      := 'CreateEventType failed: ' || SQLERRM ||
                         DBMS_UTILITY.format_error_backtrace;
  END CreateEventType;

  /* ============================================================
     STEP 4 - ProcessApproval
     Approver clicks Approve or Reject in WF notification
  ============================================================ */
  PROCEDURE ProcessApproval
  (
    p_item_type          IN  VARCHAR2,
    p_item_key           IN  VARCHAR2,
    p_action             IN  VARCHAR2,
    p_approver_person_id IN  NUMBER,
    p_comments           IN  VARCHAR2    DEFAULT NULL,
    x_return_status      OUT VARCHAR2,
    x_msg_data           OUT VARCHAR2
  ) IS
    l_activity_version_id  NUMBER;
    l_event_id             NUMBER;
    l_initiator_role       VARCHAR2(320);
    l_initiator_person_id  NUMBER;
    l_activity_name        VARCHAR2(80);
    l_notif_id             NUMBER;
    l_msg_body             VARCHAR2(4000);
    l_bes_params           WF_PARAMETER_LIST_T := WF_PARAMETER_LIST_T();
  BEGIN
    x_return_status := FND_API.G_RET_STS_SUCCESS;

    IF UPPER(p_action) NOT IN ('APPROVED', 'REJECTED') THEN
      x_return_status := FND_API.G_RET_STS_ERROR;
      x_msg_data      := 'Invalid action: ' || p_action ||
                         '. Must be APPROVED or REJECTED.';
      RETURN;
    END IF;

    -- Read from WF attributes
    l_initiator_person_id :=
      WF_ENGINE.GetItemAttrNumber(p_item_type, p_item_key, 'INITIATOR_PERSON_ID');
    l_activity_name :=
      WF_ENGINE.GetItemAttrText  (p_item_type, p_item_key, 'ACTIVITY_NAME');
    l_initiator_role :=
      WF_ENGINE.GetItemAttrText  (p_item_type, p_item_key, 'INITIATOR_ROLE');

    -- Update status attributes
    WF_ENGINE.SetItemAttrText
      (p_item_type, p_item_key, 'REQUEST_STATUS',        UPPER(p_action));
    WF_ENGINE.SetItemAttrText
      (p_item_type, p_item_key, 'APPROVAL_COMMENTS',     p_comments);
    WF_ENGINE.SetItemAttrNumber
      (p_item_type, p_item_key, 'APPROVED_BY_PERSON_ID', p_approver_person_id);
    WF_ENGINE.SetItemAttrDate
      (p_item_type, p_item_key, 'APPROVED_DATE',         SYSDATE);
    WF_ENGINE.SetItemAttrText
      (p_item_type, p_item_key, 'APPROVER_NAME',
       Get_Person_Name(p_approver_person_id));

    IF UPPER(p_action) = 'APPROVED' THEN
      -- ============================================================
      -- APPROVED: Execute final OTA API insert
      -- ============================================================
      ExecuteFinalInsert
      (
        p_item_type           => p_item_type,
        p_item_key            => p_item_key,
        x_return_status       => x_return_status,
        x_msg_data            => x_msg_data,
        x_activity_version_id => l_activity_version_id,
        x_event_id            => l_event_id
      );

      IF x_return_status = FND_API.G_RET_STS_SUCCESS THEN
        WF_ENGINE.SetItemAttrNumber
          (p_item_type, p_item_key, 'ACTIVITY_VERSION_ID', l_activity_version_id);
        WF_ENGINE.SetItemAttrNumber
          (p_item_type, p_item_key, 'EVENT_ID',            l_event_id);

        l_msg_body :=
          'Your Training Event Type request has been APPROVED.'       || CHR(10) ||
          CHR(10) ||
          'Course              : ' || l_activity_name                 || CHR(10) ||
          'Activity Version ID : ' || TO_CHAR(l_activity_version_id)  || CHR(10) ||
          'Event ID            : ' || TO_CHAR(l_event_id)             || CHR(10) ||
          'Approved By         : ' || Get_Person_Name(p_approver_person_id) || CHR(10) ||
          'Comments            : ' || NVL(p_comments, 'None');

        l_notif_id := WF_NOTIFICATION.Send
        (
          role         => l_initiator_role,
          msg_type     => p_item_type,
          msg_name     => 'OTA_EVENT_APPROVED_MSG',
          due_date     => NULL,
          callback     => NULL,
          context      => p_item_key,
          send_comment => l_msg_body,
          priority     => 50
        );

        -- Raise approved Business Event
        l_bes_params.EXTEND(3);
        l_bes_params(1) := WF_PARAMETER_T('WF_ITEM_KEY',
                                           p_item_key);
        l_bes_params(2) := WF_PARAMETER_T('ACTIVITY_VERSION_ID',
                                           TO_CHAR(l_activity_version_id));
        l_bes_params(3) := WF_PARAMETER_T('EVENT_ID',
                                           TO_CHAR(l_event_id));
        WF_EVENT.Raise
        (
          p_event_name => 'oracle.apps.xx.ota.eventtype.approved',
          p_event_key  => p_item_key,
          p_parameters => l_bes_params
        );

        WF_ENGINE.CompleteActivity
        (
          itemtype => p_item_type,
          itemkey  => p_item_key,
          activity => 'OTA_EVENT_APPROVAL',
          result   => 'APPROVED'
        );

        x_msg_data := 'Approved. Activity Version ID=' ||
                      TO_CHAR(l_activity_version_id)   ||
                      ' Event ID=' || TO_CHAR(l_event_id);
      END IF;

    ELSE
      -- ============================================================
      -- REJECTED: Notify requester
      -- ============================================================
      l_msg_body :=
        'Your Training Event Type request has been REJECTED.'         || CHR(10) ||
        CHR(10) ||
        'Course      : ' || l_activity_name                           || CHR(10) ||
        'Rejected By : ' || Get_Person_Name(p_approver_person_id)     || CHR(10) ||
        'Reason      : ' || NVL(p_comments, 'No reason provided.')    || CHR(10) ||
        CHR(10) ||
        'Please review and resubmit if required.';

      l_notif_id := WF_NOTIFICATION.Send
      (
        role         => l_initiator_role,
        msg_type     => p_item_type,
        msg_name     => 'OTA_EVENT_REJECTED_MSG',
        due_date     => NULL,
        callback     => NULL,
        context      => p_item_key,
        send_comment => l_msg_body,
        priority     => 50
      );

      WF_ENGINE.CompleteActivity
      (
        itemtype => p_item_type,
        itemkey  => p_item_key,
        activity => 'OTA_EVENT_APPROVAL',
        result   => 'REJECTED'
      );

      x_msg_data := 'Rejected. Requester notified.';
    END IF;

    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      x_return_status := FND_API.G_RET_STS_UNEXP_ERROR;
      x_msg_data      := 'ProcessApproval failed: ' || SQLERRM ||
                         DBMS_UTILITY.format_error_backtrace;
  END ProcessApproval;

  /* ============================================================
     STEP 5 - ExecuteFinalInsert
     Reads ALL data from WF_ITEM_ATTRIBUTE_VALUES
     Calls OTA standard APIs
  ============================================================ */
  
  PROCEDURE ExecuteFinalInsert
(
  p_item_type             IN  VARCHAR2,
  p_item_key              IN  VARCHAR2,
  x_return_status         OUT VARCHAR2,
  x_msg_data              OUT VARCHAR2,
  x_activity_version_id   OUT NUMBER,
  x_event_id              OUT NUMBER
) IS
  l_business_group_id     NUMBER;
  l_org_id                NUMBER;
  l_activity_name         VARCHAR2(80);
  l_activity_type         VARCHAR2(30);
  l_description           VARCHAR2(4000);
  l_duration              NUMBER;
  l_duration_units        VARCHAR2(30);
  l_intended_audience     VARCHAR2(4000);
  l_activity_start_date   DATE;
  l_activity_end_date     DATE;
  l_vendor_id             NUMBER;
  l_maximum_attendees     NUMBER;
  l_minimum_attendees     NUMBER;
  l_language_id           NUMBER;
  l_user_status           VARCHAR2(30);
  l_event_title           VARCHAR2(80);
  l_event_type            VARCHAR2(30);
  l_event_start_date      DATE;
  l_event_end_date        DATE;
  l_event_status          VARCHAR2(30);
  l_location_id           NUMBER;
  l_trainer_id            NUMBER;
  l_price_basis           VARCHAR2(30);
  l_currency_code         VARCHAR2(15);
  l_standard_price        NUMBER;
  l_max_event_attendees   NUMBER;
  l_min_event_attendees   NUMBER;
  l_booking_deadline      DATE;
  l_enrolment_end_date    DATE;
  -- API output variables
  l_activity_version_id   OTA_ACTIVITY_VERSIONS.ACTIVITY_VERSION_ID%TYPE;
  l_activity_ovn          NUMBER := NULL;  -- API manages this
  l_event_id              OTA_EVENTS.EVENT_ID%TYPE;
  l_event_ovn             NUMBER := NULL;  -- API manages this
  l_return_status         VARCHAR2(1);
  l_msg_count             NUMBER;
  l_msg_data              VARCHAR2(4000);
BEGIN
  x_return_status := FND_API.G_RET_STS_SUCCESS;

  -- Read all values from WF attributes
  l_business_group_id   :=
    WF_ENGINE.GetItemAttrNumber(p_item_type, p_item_key, 'BUSINESS_GROUP_ID');
  l_org_id              :=
    WF_ENGINE.GetItemAttrNumber(p_item_type, p_item_key, 'ORG_ID');
  l_activity_name       :=
    WF_ENGINE.GetItemAttrText  (p_item_type, p_item_key, 'ACTIVITY_NAME');
  l_activity_type       :=
    WF_ENGINE.GetItemAttrText  (p_item_type, p_item_key, 'ACTIVITY_TYPE');
  l_description         :=
    WF_ENGINE.GetItemAttrText  (p_item_type, p_item_key, 'DESCRIPTION');
  l_duration            :=
    WF_ENGINE.GetItemAttrNumber(p_item_type, p_item_key, 'DURATION');
  l_duration_units      :=
    WF_ENGINE.GetItemAttrText  (p_item_type, p_item_key, 'DURATION_UNITS');
  l_intended_audience   :=
    WF_ENGINE.GetItemAttrText  (p_item_type, p_item_key, 'INTENDED_AUDIENCE');
  l_activity_start_date :=
    WF_ENGINE.GetItemAttrDate  (p_item_type, p_item_key, 'ACTIVITY_START_DATE');
  l_activity_end_date   :=
    WF_ENGINE.GetItemAttrDate  (p_item_type, p_item_key, 'ACTIVITY_END_DATE');
  l_vendor_id           :=
    WF_ENGINE.GetItemAttrNumber(p_item_type, p_item_key, 'VENDOR_ID');
  l_maximum_attendees   :=
    WF_ENGINE.GetItemAttrNumber(p_item_type, p_item_key, 'MAXIMUM_ATTENDEES');
  l_minimum_attendees   :=
    WF_ENGINE.GetItemAttrNumber(p_item_type, p_item_key, 'MINIMUM_ATTENDEES');
  l_language_id         :=
    WF_ENGINE.GetItemAttrNumber(p_item_type, p_item_key, 'LANGUAGE_ID');
  l_user_status         :=
    WF_ENGINE.GetItemAttrText  (p_item_type, p_item_key, 'USER_STATUS');
  l_event_title         :=
    WF_ENGINE.GetItemAttrText  (p_item_type, p_item_key, 'EVENT_TITLE');
  l_event_type          :=
    WF_ENGINE.GetItemAttrText  (p_item_type, p_item_key, 'EVENT_TYPE');
  l_event_start_date    :=
    WF_ENGINE.GetItemAttrDate  (p_item_type, p_item_key, 'EVENT_START_DATE');
  l_event_end_date      :=
    WF_ENGINE.GetItemAttrDate  (p_item_type, p_item_key, 'EVENT_END_DATE');
  l_event_status        :=
    WF_ENGINE.GetItemAttrText  (p_item_type, p_item_key, 'EVENT_STATUS');
  l_location_id         :=
    WF_ENGINE.GetItemAttrNumber(p_item_type, p_item_key, 'LOCATION_ID');
  l_trainer_id          :=
    WF_ENGINE.GetItemAttrNumber(p_item_type, p_item_key, 'TRAINER_ID');
  l_price_basis         :=
    WF_ENGINE.GetItemAttrText  (p_item_type, p_item_key, 'PRICE_BASIS');
  l_currency_code       :=
    WF_ENGINE.GetItemAttrText  (p_item_type, p_item_key, 'CURRENCY_CODE');
  l_standard_price      :=
    WF_ENGINE.GetItemAttrNumber(p_item_type, p_item_key, 'STANDARD_PRICE');
  l_max_event_attendees :=
    WF_ENGINE.GetItemAttrNumber(p_item_type, p_item_key, 'MAX_EVENT_ATTENDEES');
  l_min_event_attendees :=
    WF_ENGINE.GetItemAttrNumber(p_item_type, p_item_key, 'MIN_EVENT_ATTENDEES');
  l_booking_deadline    :=
    WF_ENGINE.GetItemAttrDate  (p_item_type, p_item_key, 'BOOKING_DEADLINE');
  l_enrolment_end_date  :=
    WF_ENGINE.GetItemAttrDate  (p_item_type, p_item_key, 'ENROLMENT_END_DATE');

  -- ================================================================
  -- FINAL INSERT 1: OTA_ACTIVITY_VERSION_API.Create_Activity_Version
  -- Using exact parameter names from all_arguments query
  -- NOTE: No p_return_status on this API - raises exception on error
  -- ================================================================
  BEGIN
    OTA_ACTIVITY_VERSION_API.Create_Activity_Version
    (
      p_effective_date          => l_activity_start_date,
      p_validate                => FALSE,
      p_activity_id             => NULL,
      p_superseded_by_act_version_id => NULL,
      p_developer_organization_id    => NULL,
      p_controlling_person_id   => NULL,
      p_version_name            => l_activity_name,
      p_comments                => NULL,
      p_description             => l_description,
      p_duration                => l_duration,
      p_duration_units          => l_duration_units,
      p_end_date                => l_activity_end_date,
      p_intended_audience       => l_intended_audience,
      p_language_id             => l_language_id,
      p_maximum_attendees       => l_maximum_attendees,
      p_minimum_attendees       => l_minimum_attendees,
      p_objectives              => NULL,
      p_start_date              => l_activity_start_date,
      p_success_criteria        => NULL,
      p_user_status             => l_user_status,
      p_vendor_id               => l_vendor_id,
      p_actual_cost             => NULL,
      p_budget_cost             => NULL,
      p_budget_currency_code    => NULL,
      p_expenses_allowed        => NULL,
      p_professional_credit_type => NULL,
      p_professional_credits    => NULL,
      p_maximum_internal_attendees => NULL,
      p_tav_information_category => NULL,
      p_tav_information1        => NULL,
      p_tav_information2        => NULL,
      p_tav_information3        => NULL,
      p_tav_information4        => NULL,
      p_tav_information5        => NULL,
      p_tav_information6        => NULL,
      p_tav_information7        => NULL,
      p_tav_information8        => NULL,
      p_tav_information9        => NULL,
      p_tav_information10       => NULL,
      p_tav_information11       => NULL,
      p_tav_information12       => NULL,
      p_tav_information13       => NULL,
      p_tav_information14       => NULL,
      p_tav_information15       => NULL,
      p_tav_information16       => NULL,
      p_tav_information17       => NULL,
      p_tav_information18       => NULL,
      p_tav_information19       => NULL,
      p_tav_information20       => NULL,
      p_inventory_item_id       => NULL,
      p_organization_id         => NULL,
      p_rco_id                  => NULL,
      p_version_code            => NULL,
      p_keywords                => NULL,
      p_business_group_id       => l_business_group_id,
      p_activity_version_id     => l_activity_version_id,  -- OUT
      p_object_version_number   => l_activity_ovn,          -- OUT
      p_data_source             => NULL,
      p_competency_update_level => NULL,
      p_eres_enabled            => NULL
    );
  EXCEPTION
    WHEN OTHERS THEN
      x_return_status := FND_API.G_RET_STS_UNEXP_ERROR;
      x_msg_data      := 'OTA_ACTIVITY_VERSION_API failed: ' || SQLERRM ||
                         DBMS_UTILITY.format_error_backtrace;
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'REQUEST_STATUS', 'ERROR');
      WF_ENGINE.SetItemAttrText
        (p_item_type, p_item_key, 'ERROR_MESSAGE',  x_msg_data);
      RETURN;
  END;

  -- ================================================================
  -- FINAL INSERT 2: OTA_EVENT_SWI.Create_Event
  -- Using exact parameter names from all_arguments query
  -- NOTE: p_validate is NUMBER (0=no validate), p_event_id is IN
  --       p_course_start_date / p_course_end_date (not date_start/end)
  -- ================================================================
  OTA_EVENT_SWI.Create_Event
  (
    p_effective_date          => l_event_start_date,
    p_event_id                => NULL,               -- IN: NULL = generate new
    p_vendor_id               => l_vendor_id,
    p_activity_version_id     => l_activity_version_id,
    p_business_group_id       => l_business_group_id,
    p_organization_id         => NULL,
    p_event_type              => l_event_type,
    p_object_version_number   => l_event_ovn,        -- OUT
    p_title                   => l_event_title,
    p_budget_cost             => NULL,
    p_actual_cost             => NULL,
    p_budget_currency_code    => NULL,
    p_centre                  => NULL,
    p_comments                => NULL,
    p_course_end_date         => l_event_end_date,   -- correct param name
    p_course_end_time         => NULL,
    p_course_start_date       => l_event_start_date, -- correct param name
    p_course_start_time       => NULL,
    p_duration                => l_duration,
    p_duration_units          => l_duration_units,
    p_enrolment_end_date      => l_enrolment_end_date,
    p_enrolment_start_date    => NULL,
    p_language_id             => l_language_id,
    p_user_status             => l_user_status,
    p_development_event_type  => NULL,
    p_event_status            => l_event_status,
    p_price_basis             => l_price_basis,
    p_currency_code           => l_currency_code,
    p_maximum_attendees       => l_max_event_attendees,
    p_maximum_internal_attendees => NULL,
    p_minimum_attendees       => l_min_event_attendees,
    p_standard_price          => l_standard_price,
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
    p_owner_id                => l_trainer_id,
    p_line_id                 => NULL,
    p_org_id                  => l_org_id,
    p_training_center_id      => NULL,
    p_location_id             => l_location_id,
    p_offering_id             => NULL,
    p_timezone                => NULL,
    p_parent_offering_id      => NULL,
    p_validate                => 0,                  -- NUMBER: 0=no validate
    p_return_status           => l_return_status,    -- OUT
    p_data_source             => NULL,
    p_event_availability      => NULL
  );

  -- Get the event_id that was generated
  -- OTA_EVENT_SWI does not return event_id directly;
  -- retrieve it from the sequence-generated row
  BEGIN
    SELECT event_id
    INTO   l_event_id
    FROM   ota_events
    WHERE  activity_version_id = l_activity_version_id
    AND    title                = l_event_title
    AND    ROWNUM               = 1
    ORDER  BY creation_date DESC;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      l_event_id := NULL;
  END;

  IF NVL(l_return_status, 'E') <> FND_API.G_RET_STS_SUCCESS THEN
    ROLLBACK;
    x_return_status := l_return_status;
    x_msg_data      := 'OTA_EVENT_SWI.Create_Event failed. Status: ' ||
                       l_return_status;
    WF_ENGINE.SetItemAttrText
      (p_item_type, p_item_key, 'REQUEST_STATUS', 'ERROR');
    WF_ENGINE.SetItemAttrText
      (p_item_type, p_item_key, 'ERROR_MESSAGE',  x_msg_data);
    RETURN;
  END IF;

  -- Mark completed
  WF_ENGINE.SetItemAttrText
    (p_item_type, p_item_key, 'REQUEST_STATUS',      'COMPLETED');
  WF_ENGINE.SetItemAttrNumber
    (p_item_type, p_item_key, 'ACTIVITY_VERSION_ID', l_activity_version_id);
  WF_ENGINE.SetItemAttrNumber
    (p_item_type, p_item_key, 'EVENT_ID',            l_event_id);
  WF_ENGINE.SetItemAttrDate
    (p_item_type, p_item_key, 'COMPLETED_DATE',      SYSDATE);

  COMMIT;
  x_activity_version_id := l_activity_version_id;
  x_event_id            := l_event_id;
  x_return_status       := FND_API.G_RET_STS_SUCCESS;
  x_msg_data            := 'Activity Version ID=' ||
                           TO_CHAR(l_activity_version_id) ||
                           ' Event ID=' || TO_CHAR(l_event_id) || ' created.';
  FND_FILE.PUT_LINE(FND_FILE.LOG,
    'ExecuteFinalInsert SUCCESS: ' || x_msg_data);
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    x_return_status := FND_API.G_RET_STS_UNEXP_ERROR;
    x_msg_data      := 'ExecuteFinalInsert failed: ' || SQLERRM ||
                       DBMS_UTILITY.format_error_backtrace;
    WF_ENGINE.SetItemAttrText
      (p_item_type, p_item_key, 'REQUEST_STATUS', 'ERROR');
    WF_ENGINE.SetItemAttrText
      (p_item_type, p_item_key, 'ERROR_MESSAGE',   x_msg_data);
    COMMIT;
END ExecuteFinalInsert;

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


  PROCEDURE Add_Address (
    p_emp_num           IN VARCHAR2 DEFAULT NULL,
    p_email             IN VARCHAR2 DEFAULT NULL,
    p_username          IN VARCHAR2 DEFAULT NULL,

    -- Address Inputs (from screen)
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

    -- Standard OUT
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
    l_error_msg          VARCHAR2(4000);
    l_username           VARCHAR2(100);
    l_display_name       VARCHAR2(240);
    l_localization_code  VARCHAR2(10);
    l_user_id            NUMBER;
    l_resp_id            NUMBER;
    l_resp_appl_id       NUMBER;

    l_forward_to_role VARCHAR2(320) := 'PQH_ROLE:19013';
    l_nid NUMBER;

    ------------------------------------------------------------
    -- Attribute Helpers
    ------------------------------------------------------------
    PROCEDURE set_attr(p_name IN VARCHAR2, p_value IN VARCHAR2) IS
    BEGIN
        WF_ENGINE.SETITEMATTRTEXT('HRSSA', l_item_key, p_name, p_value);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    PROCEDURE set_attr_num(p_name IN VARCHAR2, p_value IN NUMBER) IS
    BEGIN
        WF_ENGINE.SETITEMATTRNUMBER('HRSSA', l_item_key, p_name, p_value);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

    PROCEDURE set_attr_date(p_name IN VARCHAR2, p_value IN DATE) IS
    BEGIN
        WF_ENGINE.SETITEMATTRDATE('HRSSA', l_item_key, p_name, p_value);
    EXCEPTION WHEN OTHERS THEN NULL;
    END;

BEGIN
    x_return_status := 'E';
    x_msg_data      := NULL;

    ------------------------------------------------------------
    -- 1. Username
    ------------------------------------------------------------
    l_username := 'SYSADMIN';

    ------------------------------------------------------------
    -- 2. Employee Fetch
    ------------------------------------------------------------
    BEGIN
        SELECT papf.person_id,
               papf.business_group_id,
               paaf.assignment_id,
               paaf.organization_id
        INTO   l_person_id,
               l_business_group_id,
               l_assignment_id,
               l_org_id
        FROM   per_all_people_f papf,
               per_all_assignments_f paaf
        WHERE  papf.person_id = paaf.person_id
        AND    papf.employee_number = p_emp_num
        AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND    SYSDATE BETWEEN paaf.effective_start_date AND paaf.effective_end_date
        AND    paaf.primary_flag = 'Y'
        AND    paaf.assignment_type = 'E';
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'Employee not found';
            OPEN p_recordset FOR
            SELECT NULL, NULL, NULL, 'ERROR', x_msg_data FROM DUAL;
            RETURN;
    END;

    ------------------------------------------------------------
    -- 3. Display Name
    ------------------------------------------------------------
    SELECT full_name
    INTO   l_display_name
    FROM   per_all_people_f
    WHERE  person_id = l_person_id
    AND    SYSDATE BETWEEN effective_start_date AND effective_end_date;

    ------------------------------------------------------------
    -- 4. Localization
    ------------------------------------------------------------
    SELECT NVL(legislation_code,'US')
    INTO   l_localization_code
    FROM   per_business_groups
    WHERE  business_group_id = l_business_group_id;

    ------------------------------------------------------------
    -- 5. FND User
    ------------------------------------------------------------
    SELECT user_id INTO l_user_id
    FROM fnd_user
    WHERE user_name = l_username
    AND ROWNUM = 1;

    ------------------------------------------------------------
    -- 6. Responsibility
    ------------------------------------------------------------
    SELECT responsibility_id, application_id
    INTO l_resp_id, l_resp_appl_id
    FROM fnd_responsibility
    WHERE application_id = 800
    AND ROWNUM = 1;

    ------------------------------------------------------------
    -- 7. Init Context
    ------------------------------------------------------------
    fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);

    DBMS_APPLICATION_INFO.set_client_info(l_org_id);
    MO_GLOBAL.set_policy_context('S', l_org_id);

    ------------------------------------------------------------
    -- 8. Item Key
    ------------------------------------------------------------
    SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL INTO l_item_key FROM DUAL;

    ------------------------------------------------------------
    -- 9. XML (ADDRESS PAYLOAD)
    ------------------------------------------------------------
    l_xml_data :=
    '<TRANSACTION>' ||
      '<PERSON_ID>' || l_person_id || '</PERSON_ID>' ||
      '<ASSIGNMENT_ID>' || l_assignment_id || '</ASSIGNMENT_ID>' ||
      '<ADDRESS>' ||
        '<EFFECTIVE_DATE>' || TO_CHAR(p_effective_date,'YYYY-MM-DD') || '</EFFECTIVE_DATE>' ||
        '<GOVERNORATE>' || p_governorate || '</GOVERNORATE>' ||
        '<AREA>' || NVL(p_area,'') || '</AREA>' ||
        '<BLOCK>' || p_block || '</BLOCK>' ||
        '<STREET>' || p_street || '</STREET>' ||
        '<BUILDING>' || p_building || '</BUILDING>' ||
        '<FLOOR>' || NVL(p_floor,'') || '</FLOOR>' ||
        '<APARTMENT>' || NVL(p_apartment,'') || '</APARTMENT>' ||
        '<MOBILE>' || NVL(p_mobile_number,'') || '</MOBILE>' ||
        '<PHONE_EXT>' || NVL(p_phone_extension,'') || '</PHONE_EXT>' ||
      '</ADDRESS>' ||
    '</TRANSACTION>';

    ------------------------------------------------------------
    -- 10. Insert Transaction
    ------------------------------------------------------------
    INSERT INTO hr_api_transactions (
        transaction_id, item_key, process_name, status,
        creator_person_id, creation_date, transaction_document,
        transaction_privilege, transaction_ref_table, transaction_ref_id,
        transaction_type, assignment_id, selected_person_id,
        item_type, api_addtnl_info, transaction_effective_date,
        section_display_name
    )
    VALUES (
        hr_api_transactions_s.NEXTVAL,
        l_item_key,
        'HR_PERSONAL_INFO_JSP_PRC',
        'Y',
        l_person_id,
        SYSDATE,
        l_xml_data,
        'PRIVATE',
        'HR_API_TRANSACTIONS',
        hr_api_transactions_s.CURRVAL,
        'WF',
        l_assignment_id,
        l_person_id,
        'HRSSA',
        'ADDRESS_ADD',
        p_effective_date,
        'Address'
    )
    RETURNING transaction_id INTO l_transaction_id;

    COMMIT;

    ------------------------------------------------------------
    -- 11. Workflow Init
    ------------------------------------------------------------
    WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');

    set_attr_num('TRANSACTION_ID', l_transaction_id);
    set_attr_num('CURRENT_PERSON_ID', l_person_id);
    set_attr_num('CURRENT_ASSIGNMENT_ID', l_assignment_id);
    set_attr_date('CURRENT_EFFECTIVE_DATE', p_effective_date);

    set_attr('USER_NAME', l_username);
    set_attr('CREATOR_PERSON_DISPLAY_NAME', l_display_name);

    set_attr('HR_SECTION_DISPLAY_NAME', 'Address');
    set_attr('PROCESS_DISPLAY_NAME', 'Personal Information - Address');

    UPDATE hr_api_transactions
    SET status = 'S'
    WHERE transaction_id = l_transaction_id;

    COMMIT;

    ------------------------------------------------------------
    -- 12. Start Workflow
    ------------------------------------------------------------
    WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);

    ------------------------------------------------------------
    -- 13. Simple Notification (same pattern simplified)
    ------------------------------------------------------------
    l_nid := WF_NOTIFICATION.SEND(
                 role     => l_username,
                 msg_type => 'HRSSA',
                 msg_name => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG');

    l_notification_id := l_nid;

    ------------------------------------------------------------
    -- 14. Output
    ------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT l_transaction_id,
               l_item_key,
               l_notification_id,
               'SUCCESS',
               'Address submitted successfully'
        FROM DUAL;

    x_return_status := 'S';
    x_msg_data      := 'SUCCESS';

    COMMIT;

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        x_return_status := 'E';
        x_msg_data := SQLERRM;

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
 
    l_username := NVL(p_username, 'SYSADMIN');
 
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
    p_item_type          IN  VARCHAR2,
    p_item_key           IN  VARCHAR2,
    p_action             IN  VARCHAR2,
    p_emp_num            IN  VARCHAR2 DEFAULT NULL,
    p_email              IN  VARCHAR2 DEFAULT NULL,
    p_username           IN  VARCHAR2 DEFAULT NULL,
    p_comments           IN  VARCHAR2 DEFAULT NULL,
    x_return_status      OUT VARCHAR2,
    x_msg_data           OUT VARCHAR2
  ) IS
    -- Approver
    l_approver_person_id    NUMBER;
    l_approver_name         VARCHAR2(240);
    l_approver_emp_num      VARCHAR2(30);
 
    -- Transaction-level fields
    l_txn_id                NUMBER;
    l_addtnl_info           VARCHAR2(100);
    l_creator_person_id     NUMBER;
    l_assignment_id         NUMBER;
    l_xml                   CLOB;
    l_xmltype               XMLTYPE;
 
    -- Parsed Kuwait fields
    l_effective_date_str    VARCHAR2(20);
    l_effective_date        DATE;
    l_governorate           VARCHAR2(240);
    l_area                  VARCHAR2(240);
    l_block                 VARCHAR2(240);
    l_street                VARCHAR2(240);
    l_building              VARCHAR2(240);
    l_floor                 VARCHAR2(240);
    l_apartment             VARCHAR2(240);
    l_mobile                VARCHAR2(60);
    l_phone_ext             VARCHAR2(60);
    l_xml_address_id        NUMBER;
    l_xml_ovn               NUMBER;
 
    -- Mapped HR columns
    l_address_line1         VARCHAR2(240);
    l_address_line2         VARCHAR2(240);
    l_address_line3         VARCHAR2(240);
    l_town_or_city          VARCHAR2(30);
    l_region_1              VARCHAR2(120);
    l_telephone_1           VARCHAR2(60);
    l_telephone_2           VARCHAR2(60);
 
    -- HR_PERSON_ADDRESS_API output
    l_out_address_id        NUMBER;
    l_out_ovn               NUMBER;
    l_update_ovn            NUMBER;
 
    -- Existing primary address (for end-dating during ADD)
    l_existing_addr_id      NUMBER;
    l_existing_ovn          NUMBER;
 
    -- Existing-row snapshot for UPDATE NVL-merge
    l_curr_line1            VARCHAR2(240);
    l_curr_line2            VARCHAR2(240);
    l_curr_line3            VARCHAR2(240);
    l_curr_city             VARCHAR2(30);
    l_curr_region_1         VARCHAR2(120);
    l_curr_country          VARCHAR2(60);
    l_curr_tel_1            VARCHAR2(60);
    l_curr_tel_2            VARCHAR2(60);
    l_curr_style            VARCHAR2(30);
    l_curr_addr_type        VARCHAR2(30);
    l_curr_primary          VARCHAR2(1);
 
    -- Notification
    l_emp_num               VARCHAR2(30);
    l_initiator_role        VARCHAR2(320);
    l_initiator_name        VARCHAR2(240);
    l_notif_id              NUMBER;
    l_msg_body              VARCHAR2(4000);
 
    l_line3_parts           VARCHAR2(240);
 
    -- FND context
    l_user_id               NUMBER := 1447;
    l_resp_id               NUMBER := 50246;
    l_resp_appl_id          NUMBER := 800;
  BEGIN
    x_return_status := 'S';
    x_msg_data      := NULL;
    FND_MSG_PUB.Initialize;
 
    DBMS_OUTPUT.PUT_LINE('========================================================');
    DBMS_OUTPUT.PUT_LINE('=== ProcessAddressApproval : START  '
                         || TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS'));
    DBMS_OUTPUT.PUT_LINE('    item_type = ' || p_item_type);
    DBMS_OUTPUT.PUT_LINE('    item_key  = ' || p_item_key);
    DBMS_OUTPUT.PUT_LINE('    action    = ' || p_action);
    DBMS_OUTPUT.PUT_LINE('    approver  = emp_num='  || NVL(p_emp_num,'-')
                         ||            ' / email='   || NVL(p_email,'-')
                         ||            ' / user='    || NVL(p_username,'-'));
    DBMS_OUTPUT.PUT_LINE('========================================================');
 
    --------------------------------------------------------------------
    -- STEP 1 : Validate inputs
    --------------------------------------------------------------------
    IF UPPER(p_action) NOT IN ('APPROVED', 'REJECTED') THEN
      x_return_status := 'E';
      x_msg_data      := 'Invalid action: ' || p_action
                         || '. Must be APPROVED or REJECTED.';
      RETURN;
    END IF;
 
    IF p_item_key IS NULL THEN
      x_return_status := 'E';
      x_msg_data      := 'p_item_key is required.';
      RETURN;
    END IF;
 
    IF p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL THEN
      x_return_status := 'E';
      x_msg_data      := 'At least one of p_emp_num / p_email / p_username '
                         || 'must be provided to identify the approver.';
      RETURN;
    END IF;
 
    --------------------------------------------------------------------
    -- STEP 2A : Init FND context
    --------------------------------------------------------------------
    fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);
 
    --------------------------------------------------------------------
    -- STEP 2B : Resolve approver
    --------------------------------------------------------------------
    BEGIN
      SELECT PPF.person_id,
             PPF.employee_number,
             PPF.full_name
      INTO   l_approver_person_id,
             l_approver_emp_num,
             l_approver_name
      FROM   per_all_people_f  PPF,
             fnd_user          FU
      WHERE  FU.employee_id  = PPF.person_id
      AND    FU.end_date     IS NULL
      AND    TRUNC(SYSDATE)  BETWEEN TRUNC(PPF.effective_start_date)
                                 AND TRUNC(PPF.effective_end_date)
      AND    (
                 ( p_emp_num  IS NOT NULL
                   AND UPPER(PPF.employee_number) = UPPER(p_emp_num)  )
              OR ( p_email    IS NOT NULL
                   AND UPPER(FU.email_address)    = UPPER(p_email)    )
              OR ( p_username IS NOT NULL
                   AND UPPER(FU.user_name)        = UPPER(p_username) )
             )
      AND    ROWNUM = 1;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        x_return_status := 'E';
        x_msg_data      := 'No active employee found for approver identifier. '
                           || 'EmpNum=' || NVL(p_emp_num,'-')
                           || ' / Email=' || NVL(p_email,'-')
                           || ' / User='  || NVL(p_username,'-');
        DBMS_OUTPUT.PUT_LINE('>>> APPROVER LOOKUP FAILED: ' || x_msg_data);
        RETURN;
    END;
 
    DBMS_OUTPUT.PUT_LINE('--- Approver resolved:');
    DBMS_OUTPUT.PUT_LINE('    person_id       = ' || TO_CHAR(l_approver_person_id));
    DBMS_OUTPUT.PUT_LINE('    employee_number = ' || l_approver_emp_num);
    DBMS_OUTPUT.PUT_LINE('    full_name       = ' || l_approver_name);
 
    --------------------------------------------------------------------
    -- STEP 3 : Fetch the transaction row
    --------------------------------------------------------------------
    BEGIN
      SELECT transaction_id,
             api_addtnl_info,
             creator_person_id,
             assignment_id,
             transaction_document
      INTO   l_txn_id,
             l_addtnl_info,
             l_creator_person_id,
             l_assignment_id,
             l_xml
      FROM   hr_api_transactions
      WHERE  item_key  = p_item_key
      AND    item_type = NVL(p_item_type, 'HRSSA')
      AND    ROWNUM    = 1;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        x_return_status := 'E';
        x_msg_data      := 'No transaction found for item_key=' || p_item_key;
        DBMS_OUTPUT.PUT_LINE('>>> FETCH FAILED: ' || x_msg_data);
        RETURN;
    END;
 
    IF l_addtnl_info NOT IN ('ADDRESS_ADD', 'ADDRESS_UPDATE') THEN
      x_return_status := 'E';
      x_msg_data      := 'Unsupported transaction type: ' || l_addtnl_info;
      RETURN;
    END IF;
 
    -- Self-approval guard
    IF l_approver_person_id = l_creator_person_id THEN
      x_return_status := 'E';
      x_msg_data      := 'Self-approval not allowed. Approver must be a '
                         || 'different employee than the initiator.';
      DBMS_OUTPUT.PUT_LINE('>>> SELF-APPROVAL BLOCKED: ' || x_msg_data);
      RETURN;
    END IF;
 
    DBMS_OUTPUT.PUT_LINE('--- Transaction fetched:');
    DBMS_OUTPUT.PUT_LINE('    transaction_id = ' || TO_CHAR(l_txn_id));
    DBMS_OUTPUT.PUT_LINE('    api_addtnl_info= ' || l_addtnl_info);
    DBMS_OUTPUT.PUT_LINE('    creator_person = ' || TO_CHAR(l_creator_person_id));
 
    --------------------------------------------------------------------
    -- STEP 4 : Parse XML payload
    --------------------------------------------------------------------
    BEGIN
      l_xmltype := XMLTYPE(l_xml);
 
      SELECT x.effective_date, x.governorate, x.area, x.block, x.street,
             x.building, x.floor_val, x.apartment, x.mobile, x.phone_ext,
             x.address_id, x.ovn
      INTO   l_effective_date_str, l_governorate, l_area, l_block, l_street,
             l_building, l_floor, l_apartment, l_mobile, l_phone_ext,
             l_xml_address_id, l_xml_ovn
      FROM   XMLTABLE('/TRANSACTION/ADDRESS'
                      PASSING l_xmltype
                      COLUMNS effective_date VARCHAR2(20)  PATH 'EFFECTIVE_DATE',
                              governorate    VARCHAR2(240) PATH 'GOVERNORATE',
                              area           VARCHAR2(240) PATH 'AREA',
                              block          VARCHAR2(240) PATH 'BLOCK',
                              street         VARCHAR2(240) PATH 'STREET',
                              building       VARCHAR2(240) PATH 'BUILDING',
                              floor_val      VARCHAR2(240) PATH 'FLOOR',
                              apartment      VARCHAR2(240) PATH 'APARTMENT',
                              mobile         VARCHAR2(60)  PATH 'MOBILE',
                              phone_ext      VARCHAR2(60)  PATH 'PHONE_EXT',
                              address_id     NUMBER        PATH 'ADDRESS_ID',
                              ovn            NUMBER        PATH 'OBJECT_VERSION_NUMBER'
                     ) x;
    EXCEPTION
      WHEN OTHERS THEN
        x_return_status := 'E';
        x_msg_data      := 'Failed parsing XML payload: ' || SQLERRM;
        DBMS_OUTPUT.PUT_LINE('>>> XML PARSE FAILED: ' || x_msg_data);
        RETURN;
    END;
 
    l_effective_date := NVL(TO_DATE(l_effective_date_str, 'YYYY-MM-DD'),
                            TRUNC(SYSDATE));
 
    --------------------------------------------------------------------
    -- STEP 5 : Map Kuwait fields to HR columns
    --------------------------------------------------------------------
    l_region_1     := l_governorate;
    l_town_or_city := l_area;
 
    IF l_block  IS NOT NULL THEN l_address_line1 := 'Block '  || l_block;  END IF;
    IF l_street IS NOT NULL THEN l_address_line2 := 'Street ' || l_street; END IF;
 
    l_line3_parts := NULL;
    IF l_building IS NOT NULL THEN
      l_line3_parts := 'Bldg ' || l_building;
    END IF;
    IF l_floor IS NOT NULL THEN
      l_line3_parts := CASE WHEN l_line3_parts IS NULL
                              THEN 'Floor ' || l_floor
                              ELSE l_line3_parts || ', Floor ' || l_floor
                       END;
    END IF;
    IF l_apartment IS NOT NULL THEN
      l_line3_parts := CASE WHEN l_line3_parts IS NULL
                              THEN 'Apt ' || l_apartment
                              ELSE l_line3_parts || ', Apt ' || l_apartment
                       END;
    END IF;
    l_address_line3 := l_line3_parts;
 
    l_telephone_1 := l_mobile;
    l_telephone_2 := l_phone_ext;
 
    --------------------------------------------------------------------
    -- STEP 6 : Look up initiator (for notification)
    --------------------------------------------------------------------
    BEGIN
      SELECT employee_number, full_name
      INTO   l_emp_num, l_initiator_name
      FROM   per_all_people_f
      WHERE  person_id = l_creator_person_id
      AND    TRUNC(SYSDATE) BETWEEN TRUNC(effective_start_date)
                                AND TRUNC(effective_end_date)
      AND    ROWNUM = 1;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        l_emp_num        := NULL;
        l_initiator_name := 'Person:' || TO_CHAR(l_creator_person_id);
    END;
 
    BEGIN
      SELECT user_name
      INTO   l_initiator_role
      FROM   fnd_user
      WHERE  employee_id = l_creator_person_id
      AND    end_date   IS NULL
      AND    ROWNUM      = 1;
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        l_initiator_role := 'PER:' || TO_CHAR(l_creator_person_id);
    END;
 
    --------------------------------------------------------------------
    -- STEP 7 : APPROVED path
    --------------------------------------------------------------------
    IF UPPER(p_action) = 'APPROVED' THEN
 
      /* -----------------------------------------------------------
         7A : ADDRESS_ADD
              A1 - end-date existing primary address (if any)
              A2 - insert the new primary address
         ----------------------------------------------------------- */
      IF l_addtnl_info = 'ADDRESS_ADD' THEN
 
        -- A1: Find and end-date the current primary address
        BEGIN
          SELECT address_id, object_version_number
          INTO   l_existing_addr_id, l_existing_ovn
          FROM   per_addresses
          WHERE  person_id    = l_creator_person_id
          AND    primary_flag = 'Y'
          AND    SYSDATE BETWEEN date_from AND NVL(date_to, SYSDATE + 1)
          AND    ROWNUM = 1;
 
          DBMS_OUTPUT.PUT_LINE('--- Existing primary address found. '
                               || 'address_id=' || TO_CHAR(l_existing_addr_id)
                               || ' - end-dating to '
                               || TO_CHAR(l_effective_date - 1,'DD-MON-YYYY'));
 
          UPDATE per_addresses
          SET    date_to               = l_effective_date - 1,
                 object_version_number = l_existing_ovn + 1,
                 last_update_date      = SYSDATE,
                 last_updated_by       = fnd_global.user_id,
                 last_update_login     = fnd_global.login_id
          WHERE  address_id            = l_existing_addr_id
          AND    object_version_number = l_existing_ovn;
 
        EXCEPTION
          WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('--- No existing primary address. '
                                 || 'New one will be the first.');
        END;
 
        -- A2: Insert the new primary address
        BEGIN
          HR_PERSON_ADDRESS_API.create_person_address
          (
            p_validate                => FALSE,
            p_effective_date          => l_effective_date,
            p_pradd_ovlapval_override => FALSE,
            p_person_id               => l_creator_person_id,
            p_primary_flag            => 'Y',
            p_style                   => 'GEN',
            p_date_from               => l_effective_date,
            p_date_to                 => NULL,
            p_address_type            => 'H',
            p_comments                => p_comments,
            p_address_line1           => l_address_line1,
            p_address_line2           => l_address_line2,
            p_address_line3           => l_address_line3,
            p_town_or_city            => l_town_or_city,
            p_region_1                => l_region_1,
            p_region_2                => NULL,
            p_region_3                => NULL,
            p_postal_code             => NULL,
            p_country                 => 'KW',
            p_telephone_number_1      => l_telephone_1,
            p_telephone_number_2      => l_telephone_2,
            p_telephone_number_3      => NULL,
            p_addr_attribute_category => NULL,
            p_addr_attribute1         => NULL,  p_addr_attribute2  => NULL,
            p_addr_attribute3         => NULL,  p_addr_attribute4  => NULL,
            p_addr_attribute5         => NULL,  p_addr_attribute6  => NULL,
            p_addr_attribute7         => NULL,  p_addr_attribute8  => NULL,
            p_addr_attribute9         => NULL,  p_addr_attribute10 => NULL,
            p_addr_attribute11        => NULL,  p_addr_attribute12 => NULL,
            p_addr_attribute13        => NULL,  p_addr_attribute14 => NULL,
            p_addr_attribute15        => NULL,  p_addr_attribute16 => NULL,
            p_addr_attribute17        => NULL,  p_addr_attribute18 => NULL,
            p_addr_attribute19        => NULL,  p_addr_attribute20 => NULL,
            p_address_id              => l_out_address_id,
            p_object_version_number   => l_out_ovn
          );
        EXCEPTION
          WHEN OTHERS THEN
            ROLLBACK;
            x_return_status := 'E';
            x_msg_data      := 'HR_PERSON_ADDRESS_API.create_person_address failed: '
                               || SQLERRM
                               || DBMS_UTILITY.format_error_backtrace;
            UPDATE hr_api_transactions
            SET    status = 'E'
            WHERE  transaction_id = l_txn_id;
            COMMIT;
            DBMS_OUTPUT.PUT_LINE('=== ProcessAddressApproval : ERROR - ' || x_msg_data);
            RETURN;
        END;
 
        DBMS_OUTPUT.PUT_LINE('--- Address ADD succeeded. address_id=' || TO_CHAR(l_out_address_id));
 
        l_msg_body :=
          'Your address ADD request has been APPROVED and saved.'   || CHR(10) ||
          CHR(10) ||
          'Employee    : ' || NVL(l_emp_num, l_initiator_name)      || CHR(10) ||
          'Address ID  : ' || TO_CHAR(l_out_address_id)             || CHR(10) ||
          'Governorate : ' || NVL(l_governorate, '-')               || CHR(10) ||
          'Area        : ' || NVL(l_area, '-')                      || CHR(10) ||
          'Block       : ' || NVL(l_block, '-')                     || CHR(10) ||
          'Street      : ' || NVL(l_street, '-')                    || CHR(10) ||
          'Building    : ' || NVL(l_building, '-')                  || CHR(10) ||
          'Floor / Apt : ' || NVL(l_floor, '-') || ' / '
                           || NVL(l_apartment, '-')                 || CHR(10) ||
          'Mobile      : ' || NVL(l_mobile, '-')                    || CHR(10) ||
          'Extension   : ' || NVL(l_phone_ext, '-')                 || CHR(10) ||
          'Country     : KW'                                        || CHR(10) ||
          'Approved by : ' || l_approver_name
                           || ' (' || l_approver_emp_num || ')'     || CHR(10) ||
          'Comments    : ' || NVL(p_comments, 'None');
 
        x_msg_data := 'ADD approved. New address_id=' || TO_CHAR(l_out_address_id);
 
      /* -----------------------------------------------------------
         7B : ADDRESS_UPDATE
         ----------------------------------------------------------- */
      ELSE
 
        IF l_xml_address_id IS NULL THEN
          ROLLBACK;
          x_return_status := 'E';
          x_msg_data      := 'ADDRESS_UPDATE transaction has no address_id in XML payload.';
          UPDATE hr_api_transactions SET status = 'E' WHERE transaction_id = l_txn_id;
          COMMIT;
          RETURN;
        END IF;
 
        -- Fetch current row for NVL-merge
        BEGIN
          SELECT address_line1, address_line2, address_line3,
                 town_or_city, region_1, country,
                 telephone_number_1, telephone_number_2,
                 style, address_type, primary_flag,
                 object_version_number
          INTO   l_curr_line1, l_curr_line2, l_curr_line3,
                 l_curr_city, l_curr_region_1, l_curr_country,
                 l_curr_tel_1, l_curr_tel_2,
                 l_curr_style, l_curr_addr_type, l_curr_primary,
                 l_update_ovn
          FROM   per_addresses
          WHERE  address_id = l_xml_address_id;
        EXCEPTION
          WHEN NO_DATA_FOUND THEN
            ROLLBACK;
            x_return_status := 'E';
            x_msg_data      := 'address_id ' || TO_CHAR(l_xml_address_id)
                               || ' no longer exists.';
            UPDATE hr_api_transactions SET status = 'E' WHERE transaction_id = l_txn_id;
            COMMIT;
            RETURN;
        END;
 
        -- NVL-merge: keep DB value if caller didn't supply
        l_address_line1 := NVL(l_address_line1, l_curr_line1);
        l_address_line2 := NVL(l_address_line2, l_curr_line2);
        l_address_line3 := NVL(l_address_line3, l_curr_line3);
        l_town_or_city  := NVL(l_town_or_city,  l_curr_city);
        l_region_1      := NVL(l_region_1,      l_curr_region_1);
        l_telephone_1   := NVL(l_telephone_1,   l_curr_tel_1);
        l_telephone_2   := NVL(l_telephone_2,   l_curr_tel_2);
 
        BEGIN
          HR_PERSON_ADDRESS_API.update_person_address
          (
            p_validate                => FALSE,
            p_effective_date          => l_effective_date,
            p_address_id              => l_xml_address_id,
            p_object_version_number   => l_update_ovn,
            p_date_from               => l_effective_date,
            p_date_to                 => NULL,
            p_address_type            => NVL(l_curr_addr_type, 'H'),
            p_comments                => p_comments,
            p_primary_flag            => NVL(l_curr_primary, 'Y'),
            p_address_line1           => l_address_line1,
            p_address_line2           => l_address_line2,
            p_address_line3           => l_address_line3,
            p_town_or_city            => l_town_or_city,
            p_region_1                => l_region_1,
            p_region_2                => NULL,
            p_region_3                => NULL,
            p_postal_code             => NULL,
            p_country                 => NVL(l_curr_country, 'KW'),
            p_telephone_number_1      => l_telephone_1,
            p_telephone_number_2      => l_telephone_2,
            p_telephone_number_3      => NULL,
            p_addr_attribute_category => NULL,
            p_addr_attribute1         => NULL,  p_addr_attribute2  => NULL,
            p_addr_attribute3         => NULL,  p_addr_attribute4  => NULL,
            p_addr_attribute5         => NULL,  p_addr_attribute6  => NULL,
            p_addr_attribute7         => NULL,  p_addr_attribute8  => NULL,
            p_addr_attribute9         => NULL,  p_addr_attribute10 => NULL,
            p_addr_attribute11        => NULL,  p_addr_attribute12 => NULL,
            p_addr_attribute13        => NULL,  p_addr_attribute14 => NULL,
            p_addr_attribute15        => NULL,  p_addr_attribute16 => NULL,
            p_addr_attribute17        => NULL,  p_addr_attribute18 => NULL,
            p_addr_attribute19        => NULL,  p_addr_attribute20 => NULL
          );
        EXCEPTION
          WHEN OTHERS THEN
            ROLLBACK;
            x_return_status := 'E';
            x_msg_data      := 'HR_PERSON_ADDRESS_API.update_person_address failed: '
                               || SQLERRM
                               || DBMS_UTILITY.format_error_backtrace;
            UPDATE hr_api_transactions SET status = 'E' WHERE transaction_id = l_txn_id;
            COMMIT;
            DBMS_OUTPUT.PUT_LINE('=== ProcessAddressApproval : ERROR - ' || x_msg_data);
            RETURN;
        END;
 
        DBMS_OUTPUT.PUT_LINE('--- Address UPDATE succeeded. address_id=' || TO_CHAR(l_xml_address_id));
 
        l_msg_body :=
          'Your address UPDATE request has been APPROVED and saved.' || CHR(10) ||
          CHR(10) ||
          'Employee    : ' || NVL(l_emp_num, l_initiator_name)       || CHR(10) ||
          'Address ID  : ' || TO_CHAR(l_xml_address_id)              || CHR(10) ||
          'Governorate : ' || NVL(l_governorate, '(unchanged)')      || CHR(10) ||
          'Area        : ' || NVL(l_area, '(unchanged)')             || CHR(10) ||
          'Block       : ' || NVL(l_block, '(unchanged)')            || CHR(10) ||
          'Street      : ' || NVL(l_street, '(unchanged)')           || CHR(10) ||
          'Building    : ' || NVL(l_building, '(unchanged)')         || CHR(10) ||
          'Floor / Apt : ' || NVL(l_floor, '(unchanged)') || ' / '
                           || NVL(l_apartment, '(unchanged)')        || CHR(10) ||
          'Mobile      : ' || NVL(l_mobile, '(unchanged)')           || CHR(10) ||
          'Extension   : ' || NVL(l_phone_ext, '(unchanged)')        || CHR(10) ||
          'Approved by : ' || l_approver_name
                           || ' (' || l_approver_emp_num || ')'      || CHR(10) ||
          'Comments    : ' || NVL(p_comments, 'None');
 
        x_msg_data := 'UPDATE approved. address_id=' || TO_CHAR(l_xml_address_id);
 
      END IF;  -- ADD vs UPDATE
 
      -- Mark transaction APPROVED
      UPDATE hr_api_transactions
      SET    status            = 'A',
             transaction_state = 'APPROVED'
      WHERE  transaction_id = l_txn_id;
 
      BEGIN
        l_notif_id := WF_NOTIFICATION.Send
        (
          role         => l_initiator_role,
          msg_type     => 'HRSSA',
          msg_name     => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG',
          due_date     => NULL,
          callback     => NULL,
          context      => p_item_key,
          send_comment => l_msg_body,
          priority     => 50
        );
      EXCEPTION
        WHEN OTHERS THEN
          DBMS_OUTPUT.PUT_LINE('--- Notification send failed (non-fatal): ' || SQLERRM);
      END;
 
      BEGIN
        WF_ENGINE.CompleteActivity
        (
          itemtype => NVL(p_item_type, 'HRSSA'),
          itemkey  => p_item_key,
          activity => 'XX_ADDRESS_APPROVAL',
          result   => 'APPROVED'
        );
      EXCEPTION
        WHEN OTHERS THEN
          DBMS_OUTPUT.PUT_LINE('--- CompleteActivity skipped (non-fatal): ' || SQLERRM);
      END;
 
    --------------------------------------------------------------------
    -- STEP 8 : REJECTED path
    --------------------------------------------------------------------
    ELSE
 
      l_msg_body :=
        'Your address ' ||
        CASE l_addtnl_info WHEN 'ADDRESS_ADD' THEN 'ADD' ELSE 'UPDATE' END
        || ' request has been REJECTED.'                             || CHR(10) ||
        CHR(10) ||
        'Employee    : ' || NVL(l_emp_num, l_initiator_name)         || CHR(10) ||
        'Governorate : ' || NVL(l_governorate, '-')                  || CHR(10) ||
        'Area        : ' || NVL(l_area, '-')                         || CHR(10) ||
        'Block       : ' || NVL(l_block, '-')                        || CHR(10) ||
        'Street      : ' || NVL(l_street, '-')                       || CHR(10) ||
        'Building    : ' || NVL(l_building, '-')                     || CHR(10) ||
        'Rejected by : ' || l_approver_name
                         || ' (' || l_approver_emp_num || ')'        || CHR(10) ||
        'Reason      : ' || NVL(p_comments, 'No reason provided.')   || CHR(10) ||
        CHR(10) ||
        'Please review and resubmit if required.';
 
      UPDATE hr_api_transactions
      SET    status            = 'R',
             transaction_state = 'REJECTED'
      WHERE  transaction_id = l_txn_id;
 
      BEGIN
        l_notif_id := WF_NOTIFICATION.Send
        (
          role         => l_initiator_role,
          msg_type     => 'HRSSA',
          msg_name     => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG',
          due_date     => NULL,
          callback     => NULL,
          context      => p_item_key,
          send_comment => l_msg_body,
          priority     => 50
        );
      EXCEPTION
        WHEN OTHERS THEN
          DBMS_OUTPUT.PUT_LINE('--- Notification send failed (non-fatal): ' || SQLERRM);
      END;
 
      BEGIN
        WF_ENGINE.CompleteActivity
        (
          itemtype => NVL(p_item_type, 'HRSSA'),
          itemkey  => p_item_key,
          activity => 'XX_ADDRESS_APPROVAL',
          result   => 'REJECTED'
        );
      EXCEPTION
        WHEN OTHERS THEN
          DBMS_OUTPUT.PUT_LINE('--- CompleteActivity skipped (non-fatal): ' || SQLERRM);
      END;
 
      x_msg_data := 'Rejected. Requester notified.';
 
    END IF;
 
    COMMIT;
 
    DBMS_OUTPUT.PUT_LINE('=== ProcessAddressApproval : '
                         || UPPER(p_action) || ' - ' || x_msg_data);
    DBMS_OUTPUT.PUT_LINE('========================================================');
 
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      x_return_status := 'E';
      x_msg_data      := 'ProcessAddressApproval failed: ' || SQLERRM
                         || DBMS_UTILITY.format_error_backtrace;
      BEGIN
        UPDATE hr_api_transactions
        SET    status = 'E'
        WHERE  item_key = p_item_key;
        COMMIT;
      EXCEPTION
        WHEN OTHERS THEN NULL;
      END;
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                              'ProcessAddressApproval', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('=== ProcessAddressApproval : ERROR - ' || x_msg_data);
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
   PROCEDURE Name : OH-50: AddEmployeeCivilId
   Description    : Adds a new Civil ID (national document) record for an
                    employee via Oracle HR standard DML workflow.
 
                    Civil ID is stored in PER_ALL_PEOPLE_F.NATIONAL_IDENTIFIER.
                    Expiry date is stored in PER_INFORMATION1 (DFF flex field,
                    standard GCC localisation column).
 
                    Oracle Standard DML Workflow:
                    STEP 1  Validate input parameters (fail-fast)
                    STEP 2  Initialise FND context
                    STEP 3  Lock & fetch current person record (FOR UPDATE NOWAIT)
                    STEP 4  Validate Civil ID is NOT already present
                    STEP 5  Validate Civil ID format / length
                    STEP 6  Validate expiry date (format + must be future)
                    STEP 7  NVL-merge incoming values over existing DB values
                    STEP 8  Call HR_PERSON_API.update_person (p_validate=FALSE)
                    STEP 9  COMMIT
                    STEP 10 Populate OUT parameters and DBMS_OUTPUT audit trail
 
                    Error Handling:
                    FND_MSG_PUB used for message stack (Oracle standard).
                    ROLLBACK on any unexpected exception.
                    Granular WHEN blocks before WHEN OTHERS.
                    ORA-00054 (NOWAIT lock) is caught separately.
 
   Change History :
   =========================================================================
   Author              Version   Dated          Details/Revision
   =========================================================================
   Md Sohail Ali       1.0       13.Apr.2026    Initial Creation
   ========================================================================= */
 
  PROCEDURE AddEmployeeCivilId
  (
    p_emp_num             IN  VARCHAR2 DEFAULT NULL,
    p_email               IN  VARCHAR2 DEFAULT NULL,
    p_civil_id            IN  VARCHAR2,
    p_civil_id_expiry     IN  VARCHAR2 DEFAULT NULL,
    x_return_status       OUT VARCHAR2,
    x_msg_data            OUT VARCHAR2
  )
  IS
    ------------------------------------------------------------------------
    -- Local Variable Declarations
    ------------------------------------------------------------------------
 
    /* Person record fields - every column passed to HR_PERSON_API must be
       fetched from the DB first; omitting any will blank it in CORRECTION
       datetrack mode.                                                       */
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
 
    /* DFF / localisation columns - PER_INFORMATION stores Civil ID expiry
       in GCC-localised HR configurations.                                  */
    l_per_information_category   PER_ALL_PEOPLE_F.PER_INFORMATION_CATEGORY%TYPE;
    l_per_information1           PER_ALL_PEOPLE_F.PER_INFORMATION1%TYPE;   -- Civil ID expiry
 
    /* API OUT variables */
    l_effective_start_date       DATE;
    l_effective_end_date         DATE;
    l_full_name                  PER_ALL_PEOPLE_F.FULL_NAME%TYPE;
    l_comment_id                 NUMBER;
    l_name_combination_warning   BOOLEAN;
    l_assign_payroll_warning     BOOLEAN;
    l_orig_hire_warning          BOOLEAN;
 
    /* Working variables */
    l_effective_date             DATE         := TRUNC(SYSDATE);
    l_datetrack_mode             VARCHAR2(30) := 'CORRECTION';
    l_parsed_expiry              DATE;
    l_dup_count                  NUMBER;
    l_msg                        VARCHAR2(4000);
 
    /* FND context - adjust to match your environment */
    l_user_id                    NUMBER       := 1447;
    l_resp_id                    NUMBER       := 50246;
    l_resp_appl_id               NUMBER       := 800;
 
  BEGIN
 
    ------------------------------------------------------------------------
    -- Initialise OUT variables up-front (Oracle standard)
    ------------------------------------------------------------------------
    x_return_status := 'S';
    x_msg_data      := NULL;
    FND_MSG_PUB.Initialize;
 
    DBMS_OUTPUT.PUT_LINE('========================================================');
    DBMS_OUTPUT.PUT_LINE('=== AddEmployeeCivilId : START  '
                         || TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS'));
    DBMS_OUTPUT.PUT_LINE('========================================================');
 
    ------------------------------------------------------------------------
    -- STEP 1A : Validate identification parameters
    ------------------------------------------------------------------------
    IF p_emp_num IS NULL AND p_email IS NULL THEN
      x_return_status := 'E';
      x_msg_data      := 'ERR-001: At least one of p_emp_num or p_email '
                         || 'must be provided.';
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'AddEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
      RETURN;
    END IF;
 
    ------------------------------------------------------------------------
    -- STEP 1B : Validate Civil ID is supplied
    ------------------------------------------------------------------------
    IF p_civil_id IS NULL THEN
      x_return_status := 'E';
      x_msg_data      := 'ERR-002: p_civil_id is required and cannot be NULL.';
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'AddEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
      RETURN;
    END IF;
 
    ------------------------------------------------------------------------
    -- STEP 2 : Initialise FND context
    --          Required before any HR API call so WHO columns are stamped.
    ------------------------------------------------------------------------
    fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);
    DBMS_OUTPUT.PUT_LINE('--- FND context initialised. User ID: '
                         || TO_CHAR(l_user_id));
 
    ------------------------------------------------------------------------
    -- STEP 3 : Lock & fetch the current person record
    --          Oracle DML standard: SELECT ... FOR UPDATE NOWAIT
    --          prevents lost-update concurrency issues.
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
             PPF.original_date_of_hire,
             PPF.per_information_category,
             PPF.per_information1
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
             l_original_date_of_hire,
             l_per_information_category,
             l_per_information1
      FROM   per_all_people_f  PPF,
             fnd_user          FU
      WHERE  FU.employee_id  = PPF.person_id
      AND    FU.end_date      IS NULL
      AND    TRUNC(SYSDATE)   BETWEEN TRUNC(PPF.effective_start_date)
                                  AND TRUNC(PPF.effective_end_date)
      AND    (
                 ( p_emp_num IS NOT NULL
                   AND UPPER(PPF.employee_number) = UPPER(p_emp_num) )
              OR ( p_email   IS NOT NULL
                   AND UPPER(FU.email_address)    = UPPER(p_email)   )
             )
      AND    ROWNUM = 1
      FOR UPDATE OF PPF.object_version_number NOWAIT;
 
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        x_return_status := 'E';
        x_msg_data      := 'ERR-003: No active employee record found. '
                           || 'EmpNum=' || NVL(p_emp_num,'(null)')
                           || ' / Email=' || NVL(p_email,'(null)');
        FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                                 'AddEmployeeCivilId', x_msg_data);
        DBMS_OUTPUT.PUT_LINE('>>> FETCH FAILED: ' || x_msg_data);
        RETURN;
 
      WHEN TOO_MANY_ROWS THEN
        x_return_status := 'E';
        x_msg_data      := 'ERR-004: Ambiguous lookup - multiple active records '
                           || 'match the supplied identifier. '
                           || 'Please provide employee number.';
        FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                                 'AddEmployeeCivilId', x_msg_data);
        DBMS_OUTPUT.PUT_LINE('>>> FETCH FAILED: ' || x_msg_data);
        RETURN;
 
      WHEN OTHERS THEN
        IF SQLCODE = -54 THEN   -- ORA-00054: resource busy (NOWAIT)
          x_return_status := 'E';
          x_msg_data      := 'ERR-005: Person record is locked by another '
                             || 'session. Please try again shortly.';
        ELSE
          x_return_status := 'E';
          x_msg_data      := 'ERR-006: Error fetching/locking person record. '
                             || SQLERRM
                             || DBMS_UTILITY.format_error_backtrace;
        END IF;
        FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                                 'AddEmployeeCivilId', x_msg_data);
        DBMS_OUTPUT.PUT_LINE('>>> FETCH FAILED: ' || x_msg_data);
        RETURN;
    END;
 
    DBMS_OUTPUT.PUT_LINE('--- Person record locked. Person ID: '
                         || TO_CHAR(l_person_id)
                         || '  OVN: ' || TO_CHAR(l_object_version_number));
 
    ------------------------------------------------------------------------
    -- STEP 4 : Validate Civil ID is NOT already present
    --          AddEmployeeCivilId must only be called when no Civil ID exists.
    --          If one already exists, the caller should use UpdateEmployeeCivilId.
    ------------------------------------------------------------------------
    IF l_national_identifier IS NOT NULL THEN
      x_return_status := 'E';
      x_msg_data      := 'ERR-007: Employee already has a Civil ID ('
                         || l_national_identifier
                         || '). Use UpdateEmployeeCivilId to modify it.';
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'AddEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
      ROLLBACK;   -- Release row lock
      RETURN;
    END IF;
 
    ------------------------------------------------------------------------
    -- STEP 5 : Validate Civil ID format / length
    --          Standard GCC Civil IDs are 12 numeric characters.
    --          Adjust the length check to your country's requirement.
    ------------------------------------------------------------------------
    IF LENGTH(TRIM(p_civil_id)) NOT BETWEEN 5 AND 20 THEN
      x_return_status := 'E';
      x_msg_data      := 'ERR-008: Civil ID length is invalid. '
                         || 'Must be between 5 and 20 characters. '
                         || 'Received: ' || p_civil_id;
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'AddEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
      ROLLBACK;
      RETURN;
    END IF;
 
    -- Uniqueness check: Civil ID must not already be assigned to another employee
    SELECT COUNT(1)
    INTO   l_dup_count
    FROM   per_all_people_f PPF2
    WHERE  UPPER(PPF2.national_identifier) = UPPER(TRIM(p_civil_id))
    AND    PPF2.person_id                 <> l_person_id
    AND    TRUNC(SYSDATE) BETWEEN TRUNC(PPF2.effective_start_date)
                              AND TRUNC(PPF2.effective_end_date);
 
    IF l_dup_count > 0 THEN
      x_return_status := 'E';
      x_msg_data      := 'ERR-009: Civil ID ''' || p_civil_id
                         || ''' is already assigned to another active employee.';
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'AddEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
      ROLLBACK;
      RETURN;
    END IF;
 
    ------------------------------------------------------------------------
    -- STEP 6 : Validate expiry date (when supplied)
    --          Format must be DD-MON-YYYY and must be a future date.
    ------------------------------------------------------------------------
    IF p_civil_id_expiry IS NOT NULL THEN
      BEGIN
        l_parsed_expiry := TO_DATE(p_civil_id_expiry, 'DD-MON-YYYY');
      EXCEPTION
        WHEN OTHERS THEN
          x_return_status := 'E';
          x_msg_data      := 'ERR-010: p_civil_id_expiry format is invalid. '
                             || 'Expected DD-MON-YYYY (e.g. 31-DEC-2030). '
                             || 'Received: ' || p_civil_id_expiry;
          FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                                   'AddEmployeeCivilId', x_msg_data);
          DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
          ROLLBACK;
          RETURN;
      END;
 
      -- Expiry date must be in the future (Civil IDs expire in the future)
      IF l_parsed_expiry <= TRUNC(SYSDATE) THEN
        x_return_status := 'E';
        x_msg_data      := 'ERR-011: p_civil_id_expiry must be a future date. '
                           || 'Value: ' || p_civil_id_expiry;
        FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                                 'AddEmployeeCivilId', x_msg_data);
        DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
        ROLLBACK;
        RETURN;
      END IF;
    END IF;
 
    ------------------------------------------------------------------------
    -- STEP 7 : NVL-merge incoming values over existing DB values.
    --          Rule: if the caller did NOT supply a value, keep the DB value.
    --          This prevents the API from blanking any column.
    --          Civil ID expiry stored in per_information1 (GCC DFF standard).
    ------------------------------------------------------------------------
    l_national_identifier      := TRIM(p_civil_id);
    l_per_information1         := NVL(TO_CHAR(l_parsed_expiry,'DD-MON-YYYY'),
                                      l_per_information1);
 
    DBMS_OUTPUT.PUT_LINE('--- Merged values ready:');
    DBMS_OUTPUT.PUT_LINE('    national_identifier : ' || l_national_identifier);
    DBMS_OUTPUT.PUT_LINE('    per_information1    : ' || NVL(l_per_information1,'(not supplied)'));
 
    ------------------------------------------------------------------------
    -- STEP 8 : Call HR_PERSON_API.update_person
    --
    --          p_validate = FALSE  => perform real DML.
    --          p_datetrack_update_mode = 'CORRECTION' => update the current
    --          row in place without creating a new datetracked row.
    --
    --          All positional parameters are passed to prevent the API from
    --          defaulting/blanking any column.
    ------------------------------------------------------------------------
    HR_PERSON_API.update_person
    (
      p_validate                     => FALSE,
      p_effective_date               => l_effective_date,
      p_datetrack_update_mode        => l_datetrack_mode,
      p_person_id                    => l_person_id,
      p_object_version_number        => l_object_version_number,      -- IN/OUT
      p_person_type_id               => l_person_type_id,
      p_last_name                    => l_last_name,
      p_applicant_number             => NULL,
      p_comments                     => NULL,
      p_date_employee_data_verified  => NULL,
      p_date_of_birth                => l_date_of_birth,
      p_email_address                => l_email_address,
      p_employee_number              => l_employee_number,            -- IN/OUT
      p_expense_check_send_to_addres => NULL,
      p_first_name                   => l_first_name,
      p_known_as                     => l_known_as,
      p_marital_status               => l_marital_status,
      p_middle_names                 => l_middle_names,
      p_nationality                  => l_nationality,
      p_national_identifier          => l_national_identifier,        -- Civil ID
      p_previous_last_name           => l_previous_last_name,
      p_registered_disabled_flag     => NULL,
      p_sex                          => l_sex,
      p_title                        => l_title,
      p_vendor_id                    => NULL,
      p_work_telephone               => NULL,
      p_attribute_category           => NULL,
      p_attribute1                   => NULL,
      p_attribute2                   => NULL,
      p_attribute3                   => NULL,
      p_attribute4                   => NULL,
      p_attribute5                   => NULL,
      p_attribute6                   => NULL,
      p_attribute7                   => NULL,
      p_attribute8                   => NULL,
      p_attribute9                   => NULL,
      p_attribute10                  => NULL,
      p_attribute11                  => NULL,
      p_attribute12                  => NULL,
      p_attribute13                  => NULL,
      p_attribute14                  => NULL,
      p_attribute15                  => NULL,
      p_attribute16                  => NULL,
      p_attribute17                  => NULL,
      p_attribute18                  => NULL,
      p_attribute19                  => NULL,
      p_attribute20                  => NULL,
      p_attribute21                  => NULL,
      p_attribute22                  => NULL,
      p_attribute23                  => NULL,
      p_attribute24                  => NULL,
      p_attribute25                  => NULL,
      p_attribute26                  => NULL,
      p_attribute27                  => NULL,
      p_attribute28                  => NULL,
      p_attribute29                  => NULL,
      p_attribute30                  => NULL,
      p_per_information_category     => l_per_information_category,
      p_per_information1             => l_per_information1,           -- Expiry date
      p_per_information2             => NULL,
      p_per_information3             => NULL,
      p_per_information4             => NULL,
      p_per_information5             => NULL,
      p_per_information6             => NULL,
      p_per_information7             => NULL,
      p_per_information8             => NULL,
      p_per_information9             => NULL,
      p_per_information10            => NULL,
      p_per_information11            => NULL,
      p_per_information12            => NULL,
      p_per_information13            => NULL,
      p_per_information14            => NULL,
      p_per_information15            => NULL,
      p_per_information16            => NULL,
      p_per_information17            => NULL,
      p_per_information18            => NULL,
      p_per_information19            => NULL,
      p_per_information20            => NULL,
      p_per_information21            => NULL,
      p_per_information22            => NULL,
      p_per_information23            => NULL,
      p_per_information24            => NULL,
      p_per_information25            => NULL,
      p_per_information26            => NULL,
      p_per_information27            => NULL,
      p_per_information28            => NULL,
      p_per_information29            => NULL,
      p_per_information30            => NULL,
      p_date_of_death                => l_date_of_death,
      p_background_check_status      => NULL,
      p_background_date_check        => NULL,
      p_blood_type                   => NULL,
      p_correspondence_language      => NULL,
      p_fast_path_employee           => NULL,
      p_fte_capacity                 => NULL,
      p_hold_applicant_date_until    => NULL,
      p_honors                       => NULL,
      p_internal_location            => NULL,
      p_last_medical_test_by         => NULL,
      p_last_medical_test_date       => NULL,
      p_mailstop                     => NULL,
      p_office_number                => NULL,
      p_on_military_service          => NULL,
      p_pre_name_adjunct             => l_pre_name_adjunct,
      p_projected_start_date         => NULL,
      p_rehire_authorizor            => NULL,
      p_rehire_recommendation        => NULL,
      p_resume_exists                => NULL,
      p_resume_last_updated          => NULL,
      p_second_passport_exists       => NULL,
      p_student_status               => NULL,
      p_work_schedule                => NULL,
      p_rehire_reason                => NULL,
      p_suffix                       => l_suffix,
      p_benefit_group_id             => NULL,
      p_receipt_of_death_cert_date   => NULL,
      p_coord_ben_med_pln_no         => NULL,
      p_coord_ben_no_cvg_flag        => NULL,
      p_coord_ben_med_ext_er         => NULL,
      p_coord_ben_med_pl_name        => NULL,
      p_coord_ben_med_insr_crr_name  => NULL,
      p_coord_ben_med_insr_crr_ident => NULL,
      p_coord_ben_med_cvg_strt_dt    => NULL,
      p_coord_ben_med_cvg_end_dt     => NULL,
      p_uses_tobacco_flag            => NULL,
      p_dpdnt_adoption_date          => NULL,
      p_dpdnt_vlntry_svce_flag       => NULL,
      p_original_date_of_hire        => l_original_date_of_hire,
      p_adjusted_svc_date            => NULL,
      p_town_of_birth                => NULL,
      p_region_of_birth              => NULL,
      p_country_of_birth             => NULL,
      p_global_person_id             => NULL,
      p_party_id                     => NULL,
      p_npw_number                   => NULL,
      p_effective_start_date         => l_effective_start_date,       -- OUT
      p_effective_end_date           => l_effective_end_date,         -- OUT
      p_full_name                    => l_full_name,                  -- OUT
      p_comment_id                   => l_comment_id,                 -- OUT
      p_name_combination_warning     => l_name_combination_warning,   -- OUT BOOLEAN
      p_assign_payroll_warning       => l_assign_payroll_warning,     -- OUT BOOLEAN
      p_orig_hire_warning            => l_orig_hire_warning           -- OUT BOOLEAN
    );
 
    ------------------------------------------------------------------------
    -- STEP 9 : COMMIT
    --          Single COMMIT after the API call.
    --          Oracle DML standard: one unit of work, one commit point.
    ------------------------------------------------------------------------
    COMMIT;
 
    ------------------------------------------------------------------------
    -- STEP 10 : Populate OUT parameters & write audit trail to DBMS_OUTPUT
    ------------------------------------------------------------------------
    x_return_status := 'S';
    x_msg_data      := 'Civil ID added successfully.'
                       || ' Employee: '    || l_employee_number
                       || ' | Person ID: ' || TO_CHAR(l_person_id)
                       || ' | Civil ID: '  || l_national_identifier
                       || ' | Expiry: '    || NVL(l_per_information1, 'Not supplied')
                       || ' | Eff From: '  || TO_CHAR(l_effective_start_date,'DD-MON-YYYY')
                       || ' | Eff To: '    || TO_CHAR(l_effective_end_date,  'DD-MON-YYYY');
 
    DBMS_OUTPUT.PUT_LINE('========================================================');
    DBMS_OUTPUT.PUT_LINE('=== AddEmployeeCivilId : SUCCESS');
    DBMS_OUTPUT.PUT_LINE('    Employee Number     : ' || l_employee_number);
    DBMS_OUTPUT.PUT_LINE('    Person ID           : ' || TO_CHAR(l_person_id));
    DBMS_OUTPUT.PUT_LINE('    Civil ID Added      : ' || l_national_identifier);
    DBMS_OUTPUT.PUT_LINE('    Expiry Date         : ' || NVL(l_per_information1,'Not supplied'));
    DBMS_OUTPUT.PUT_LINE('    Full Name           : ' || l_full_name);
    DBMS_OUTPUT.PUT_LINE('    Effective From      : ' || TO_CHAR(l_effective_start_date,'DD-MON-YYYY'));
    DBMS_OUTPUT.PUT_LINE('    Effective To        : ' || TO_CHAR(l_effective_end_date,  'DD-MON-YYYY'));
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
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'AddEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('=== AddEmployeeCivilId : ERROR (NO_DATA_FOUND) - '
                           || x_msg_data);
 
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      x_return_status := 'E';
      x_msg_data      := 'ERR-021: Duplicate value on index - '
                         || 'a unique constraint was violated. '
                         || SQLERRM
                         || DBMS_UTILITY.format_error_backtrace;
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'AddEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('=== AddEmployeeCivilId : ERROR (DUP_VAL_ON_INDEX) - '
                           || x_msg_data);
 
    WHEN OTHERS THEN
      ROLLBACK;
      x_return_status := 'E';
      x_msg_data      := 'ERR-099: Unexpected exception in AddEmployeeCivilId. '
                         || SQLERRM
                         || DBMS_UTILITY.format_error_backtrace;
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'AddEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('=== AddEmployeeCivilId : ERROR (OTHERS) - '
                           || x_msg_data);
 
  END AddEmployeeCivilId;
 
 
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
 
  PROCEDURE UpdateEmployeeCivilId
  (
    p_emp_num             IN  VARCHAR2 DEFAULT NULL,
    p_email               IN  VARCHAR2 DEFAULT NULL,
    p_new_civil_id        IN  VARCHAR2,
    p_civil_id_expiry     IN  VARCHAR2 DEFAULT NULL,
    x_return_status       OUT VARCHAR2,
    x_msg_data            OUT VARCHAR2
  )
  IS
    ------------------------------------------------------------------------
    -- Local Variable Declarations
    ------------------------------------------------------------------------
 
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
    l_per_information_category   PER_ALL_PEOPLE_F.PER_INFORMATION_CATEGORY%TYPE;
    l_per_information1           PER_ALL_PEOPLE_F.PER_INFORMATION1%TYPE;
 
    /* API OUT variables */
    l_effective_start_date       DATE;
    l_effective_end_date         DATE;
    l_full_name                  PER_ALL_PEOPLE_F.FULL_NAME%TYPE;
    l_comment_id                 NUMBER;
    l_name_combination_warning   BOOLEAN;
    l_assign_payroll_warning     BOOLEAN;
    l_orig_hire_warning          BOOLEAN;
 
    /* Working variables */
    l_effective_date             DATE         := TRUNC(SYSDATE);
    l_datetrack_mode             VARCHAR2(30) := 'CORRECTION';
    l_parsed_expiry              DATE;
    l_old_civil_id               VARCHAR2(30);   -- snapshot before update for audit
    l_dup_count                  NUMBER;
    l_msg                        VARCHAR2(4000);
 
    /* FND context */
    l_user_id                    NUMBER       := 1447;
    l_resp_id                    NUMBER       := 50246;
    l_resp_appl_id               NUMBER       := 800;
 
  BEGIN
 
    ------------------------------------------------------------------------
    -- Initialise OUT variables up-front (Oracle standard)
    ------------------------------------------------------------------------
    x_return_status := 'S';
    x_msg_data      := NULL;
    FND_MSG_PUB.Initialize;
 
    DBMS_OUTPUT.PUT_LINE('========================================================');
    DBMS_OUTPUT.PUT_LINE('=== UpdateEmployeeCivilId : START  '
                         || TO_CHAR(SYSDATE,'DD-MON-YYYY HH24:MI:SS'));
    DBMS_OUTPUT.PUT_LINE('========================================================');
 
    ------------------------------------------------------------------------
    -- STEP 1A : Validate identification parameters
    ------------------------------------------------------------------------
    IF p_emp_num IS NULL AND p_email IS NULL THEN
      x_return_status := 'E';
      x_msg_data      := 'ERR-001: At least one of p_emp_num or p_email '
                         || 'must be provided.';
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'UpdateEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
      RETURN;
    END IF;
 
    ------------------------------------------------------------------------
    -- STEP 1B : Validate new Civil ID is supplied
    ------------------------------------------------------------------------
    IF p_new_civil_id IS NULL THEN
      x_return_status := 'E';
      x_msg_data      := 'ERR-002: p_new_civil_id is required and cannot be NULL.';
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'UpdateEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
      RETURN;
    END IF;
 
    ------------------------------------------------------------------------
    -- STEP 2 : Initialise FND context
    ------------------------------------------------------------------------
    fnd_global.apps_initialize(l_user_id, l_resp_id, l_resp_appl_id);
    DBMS_OUTPUT.PUT_LINE('--- FND context initialised. User ID: '
                         || TO_CHAR(l_user_id));
 
    ------------------------------------------------------------------------
    -- STEP 3 : Lock & fetch the current person record
    --          Oracle DML standard: SELECT ... FOR UPDATE NOWAIT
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
             PPF.original_date_of_hire,
             PPF.per_information_category,
             PPF.per_information1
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
             l_original_date_of_hire,
             l_per_information_category,
             l_per_information1
      FROM   per_all_people_f  PPF,
             fnd_user          FU
      WHERE  FU.employee_id  = PPF.person_id
      AND    FU.end_date      IS NULL
      AND    TRUNC(SYSDATE)   BETWEEN TRUNC(PPF.effective_start_date)
                                  AND TRUNC(PPF.effective_end_date)
      AND    (
                 ( p_emp_num IS NOT NULL
                   AND UPPER(PPF.employee_number) = UPPER(p_emp_num) )
              OR ( p_email   IS NOT NULL
                   AND UPPER(FU.email_address)    = UPPER(p_email)   )
             )
      AND    ROWNUM = 1
      FOR UPDATE OF PPF.object_version_number NOWAIT;
 
    EXCEPTION
      WHEN NO_DATA_FOUND THEN
        x_return_status := 'E';
        x_msg_data      := 'ERR-003: No active employee record found. '
                           || 'EmpNum=' || NVL(p_emp_num,'(null)')
                           || ' / Email=' || NVL(p_email,'(null)');
        FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                                 'UpdateEmployeeCivilId', x_msg_data);
        DBMS_OUTPUT.PUT_LINE('>>> FETCH FAILED: ' || x_msg_data);
        RETURN;
 
      WHEN TOO_MANY_ROWS THEN
        x_return_status := 'E';
        x_msg_data      := 'ERR-004: Ambiguous lookup - multiple active records '
                           || 'match the supplied identifier. '
                           || 'Please provide employee number.';
        FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                                 'UpdateEmployeeCivilId', x_msg_data);
        DBMS_OUTPUT.PUT_LINE('>>> FETCH FAILED: ' || x_msg_data);
        RETURN;
 
      WHEN OTHERS THEN
        IF SQLCODE = -54 THEN
          x_return_status := 'E';
          x_msg_data      := 'ERR-005: Person record is locked by another '
                             || 'session. Please try again shortly.';
        ELSE
          x_return_status := 'E';
          x_msg_data      := 'ERR-006: Error fetching/locking person record. '
                             || SQLERRM
                             || DBMS_UTILITY.format_error_backtrace;
        END IF;
        FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                                 'UpdateEmployeeCivilId', x_msg_data);
        DBMS_OUTPUT.PUT_LINE('>>> FETCH FAILED: ' || x_msg_data);
        RETURN;
    END;
 
    DBMS_OUTPUT.PUT_LINE('--- Person record locked. Person ID: '
                         || TO_CHAR(l_person_id)
                         || '  OVN: ' || TO_CHAR(l_object_version_number));
 
    -- Snapshot current Civil ID for the audit trail
    l_old_civil_id := l_national_identifier;
 
    ------------------------------------------------------------------------
    -- STEP 4 : Validate Civil ID is currently present
    --          UpdateEmployeeCivilId requires an existing Civil ID.
    --          If none exists, caller must use AddEmployeeCivilId first.
    ------------------------------------------------------------------------
    IF l_national_identifier IS NULL THEN
      x_return_status := 'E';
      x_msg_data      := 'ERR-007: Employee does not have an existing Civil ID. '
                         || 'Use AddEmployeeCivilId to create one first.';
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'UpdateEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
      ROLLBACK;
      RETURN;
    END IF;
 
    ------------------------------------------------------------------------
    -- STEP 5 : Validate new Civil ID differs from the current value
    --          Prevent a no-op update that would cause unnecessary datetrack
    --          rows and confuse the audit history.
    ------------------------------------------------------------------------
    IF UPPER(TRIM(p_new_civil_id)) = UPPER(TRIM(l_national_identifier)) THEN
      x_return_status := 'E';
      x_msg_data      := 'ERR-008: New Civil ID (' || p_new_civil_id
                         || ') is identical to the current value. No update required.';
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'UpdateEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
      ROLLBACK;
      RETURN;
    END IF;
 
    ------------------------------------------------------------------------
    -- STEP 6 : Validate new Civil ID format / length
    ------------------------------------------------------------------------
    IF LENGTH(TRIM(p_new_civil_id)) NOT BETWEEN 5 AND 20 THEN
      x_return_status := 'E';
      x_msg_data      := 'ERR-009: New Civil ID length is invalid. '
                         || 'Must be between 5 and 20 characters. '
                         || 'Received: ' || p_new_civil_id;
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'UpdateEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
      ROLLBACK;
      RETURN;
    END IF;
 
    ------------------------------------------------------------------------
    -- STEP 7 : Validate new Civil ID uniqueness
    --          Must not already be assigned to a different active employee.
    ------------------------------------------------------------------------
    SELECT COUNT(1)
    INTO   l_dup_count
    FROM   per_all_people_f PPF2
    WHERE  UPPER(PPF2.national_identifier) = UPPER(TRIM(p_new_civil_id))
    AND    PPF2.person_id                 <> l_person_id
    AND    TRUNC(SYSDATE) BETWEEN TRUNC(PPF2.effective_start_date)
                              AND TRUNC(PPF2.effective_end_date);
 
    IF l_dup_count > 0 THEN
      x_return_status := 'E';
      x_msg_data      := 'ERR-010: New Civil ID ''' || p_new_civil_id
                         || ''' is already assigned to another active employee.';
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'UpdateEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
      ROLLBACK;
      RETURN;
    END IF;
 
    ------------------------------------------------------------------------
    -- STEP 8 : Validate expiry date (when supplied)
    --          Format must be DD-MON-YYYY and must be a future date.
    ------------------------------------------------------------------------
    IF p_civil_id_expiry IS NOT NULL THEN
      BEGIN
        l_parsed_expiry := TO_DATE(p_civil_id_expiry, 'DD-MON-YYYY');
      EXCEPTION
        WHEN OTHERS THEN
          x_return_status := 'E';
          x_msg_data      := 'ERR-011: p_civil_id_expiry format is invalid. '
                             || 'Expected DD-MON-YYYY (e.g. 31-DEC-2030). '
                             || 'Received: ' || p_civil_id_expiry;
          FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                                   'UpdateEmployeeCivilId', x_msg_data);
          DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
          ROLLBACK;
          RETURN;
      END;
 
      IF l_parsed_expiry <= TRUNC(SYSDATE) THEN
        x_return_status := 'E';
        x_msg_data      := 'ERR-012: p_civil_id_expiry must be a future date. '
                           || 'Value: ' || p_civil_id_expiry;
        FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                                 'UpdateEmployeeCivilId', x_msg_data);
        DBMS_OUTPUT.PUT_LINE('>>> VALIDATION FAILED: ' || x_msg_data);
        ROLLBACK;
        RETURN;
      END IF;
    END IF;
 
    ------------------------------------------------------------------------
    -- STEP 9 : NVL-merge incoming values over existing DB values.
    --          Apply new Civil ID unconditionally (already validated above).
    --          Apply new expiry only when supplied; keep DB value otherwise.
    ------------------------------------------------------------------------
    l_national_identifier := TRIM(p_new_civil_id);
    l_per_information1    := NVL(TO_CHAR(l_parsed_expiry,'DD-MON-YYYY'),
                                 l_per_information1);
 
    DBMS_OUTPUT.PUT_LINE('--- Merged values ready:');
    DBMS_OUTPUT.PUT_LINE('    national_identifier (old) : ' || l_old_civil_id);
    DBMS_OUTPUT.PUT_LINE('    national_identifier (new) : ' || l_national_identifier);
    DBMS_OUTPUT.PUT_LINE('    per_information1          : ' || NVL(l_per_information1,'(unchanged)'));
 
    ------------------------------------------------------------------------
    -- STEP 10 : Call HR_PERSON_API.update_person
    --
    --           p_validate = FALSE  => perform real DML.
    --           p_datetrack_update_mode = 'CORRECTION' => update in place.
    ------------------------------------------------------------------------
    HR_PERSON_API.update_person
    (
      p_validate                     => FALSE,
      p_effective_date               => l_effective_date,
      p_datetrack_update_mode        => l_datetrack_mode,
      p_person_id                    => l_person_id,
      p_object_version_number        => l_object_version_number,      -- IN/OUT
      p_person_type_id               => l_person_type_id,
      p_last_name                    => l_last_name,
      p_applicant_number             => NULL,
      p_comments                     => NULL,
      p_date_employee_data_verified  => NULL,
      p_date_of_birth                => l_date_of_birth,
      p_email_address                => l_email_address,
      p_employee_number              => l_employee_number,            -- IN/OUT
      p_expense_check_send_to_addres => NULL,
      p_first_name                   => l_first_name,
      p_known_as                     => l_known_as,
      p_marital_status               => l_marital_status,
      p_middle_names                 => l_middle_names,
      p_nationality                  => l_nationality,
      p_national_identifier          => l_national_identifier,        -- New Civil ID
      p_previous_last_name           => l_previous_last_name,
      p_registered_disabled_flag     => NULL,
      p_sex                          => l_sex,
      p_title                        => l_title,
      p_vendor_id                    => NULL,
      p_work_telephone               => NULL,
      p_attribute_category           => NULL,
      p_attribute1                   => NULL,
      p_attribute2                   => NULL,
      p_attribute3                   => NULL,
      p_attribute4                   => NULL,
      p_attribute5                   => NULL,
      p_attribute6                   => NULL,
      p_attribute7                   => NULL,
      p_attribute8                   => NULL,
      p_attribute9                   => NULL,
      p_attribute10                  => NULL,
      p_attribute11                  => NULL,
      p_attribute12                  => NULL,
      p_attribute13                  => NULL,
      p_attribute14                  => NULL,
      p_attribute15                  => NULL,
      p_attribute16                  => NULL,
      p_attribute17                  => NULL,
      p_attribute18                  => NULL,
      p_attribute19                  => NULL,
      p_attribute20                  => NULL,
      p_attribute21                  => NULL,
      p_attribute22                  => NULL,
      p_attribute23                  => NULL,
      p_attribute24                  => NULL,
      p_attribute25                  => NULL,
      p_attribute26                  => NULL,
      p_attribute27                  => NULL,
      p_attribute28                  => NULL,
      p_attribute29                  => NULL,
      p_attribute30                  => NULL,
      p_per_information_category     => l_per_information_category,
      p_per_information1             => l_per_information1,           -- Updated expiry
      p_per_information2             => NULL,
      p_per_information3             => NULL,
      p_per_information4             => NULL,
      p_per_information5             => NULL,
      p_per_information6             => NULL,
      p_per_information7             => NULL,
      p_per_information8             => NULL,
      p_per_information9             => NULL,
      p_per_information10            => NULL,
      p_per_information11            => NULL,
      p_per_information12            => NULL,
      p_per_information13            => NULL,
      p_per_information14            => NULL,
      p_per_information15            => NULL,
      p_per_information16            => NULL,
      p_per_information17            => NULL,
      p_per_information18            => NULL,
      p_per_information19            => NULL,
      p_per_information20            => NULL,
      p_per_information21            => NULL,
      p_per_information22            => NULL,
      p_per_information23            => NULL,
      p_per_information24            => NULL,
      p_per_information25            => NULL,
      p_per_information26            => NULL,
      p_per_information27            => NULL,
      p_per_information28            => NULL,
      p_per_information29            => NULL,
      p_per_information30            => NULL,
      p_date_of_death                => l_date_of_death,
      p_background_check_status      => NULL,
      p_background_date_check        => NULL,
      p_blood_type                   => NULL,
      p_correspondence_language      => NULL,
      p_fast_path_employee           => NULL,
      p_fte_capacity                 => NULL,
      p_hold_applicant_date_until    => NULL,
      p_honors                       => NULL,
      p_internal_location            => NULL,
      p_last_medical_test_by         => NULL,
      p_last_medical_test_date       => NULL,
      p_mailstop                     => NULL,
      p_office_number                => NULL,
      p_on_military_service          => NULL,
      p_pre_name_adjunct             => l_pre_name_adjunct,
      p_projected_start_date         => NULL,
      p_rehire_authorizor            => NULL,
      p_rehire_recommendation        => NULL,
      p_resume_exists                => NULL,
      p_resume_last_updated          => NULL,
      p_second_passport_exists       => NULL,
      p_student_status               => NULL,
      p_work_schedule                => NULL,
      p_rehire_reason                => NULL,
      p_suffix                       => l_suffix,
      p_benefit_group_id             => NULL,
      p_receipt_of_death_cert_date   => NULL,
      p_coord_ben_med_pln_no         => NULL,
      p_coord_ben_no_cvg_flag        => NULL,
      p_coord_ben_med_ext_er         => NULL,
      p_coord_ben_med_pl_name        => NULL,
      p_coord_ben_med_insr_crr_name  => NULL,
      p_coord_ben_med_insr_crr_ident => NULL,
      p_coord_ben_med_cvg_strt_dt    => NULL,
      p_coord_ben_med_cvg_end_dt     => NULL,
      p_uses_tobacco_flag            => NULL,
      p_dpdnt_adoption_date          => NULL,
      p_dpdnt_vlntry_svce_flag       => NULL,
      p_original_date_of_hire        => l_original_date_of_hire,
      p_adjusted_svc_date            => NULL,
      p_town_of_birth                => NULL,
      p_region_of_birth              => NULL,
      p_country_of_birth             => NULL,
      p_global_person_id             => NULL,
      p_party_id                     => NULL,
      p_npw_number                   => NULL,
      p_effective_start_date         => l_effective_start_date,       -- OUT
      p_effective_end_date           => l_effective_end_date,         -- OUT
      p_full_name                    => l_full_name,                  -- OUT
      p_comment_id                   => l_comment_id,                 -- OUT
      p_name_combination_warning     => l_name_combination_warning,   -- OUT BOOLEAN
      p_assign_payroll_warning       => l_assign_payroll_warning,     -- OUT BOOLEAN
      p_orig_hire_warning            => l_orig_hire_warning           -- OUT BOOLEAN
    );
 
    ------------------------------------------------------------------------
    -- STEP 11 : COMMIT
    --           Single COMMIT after the API call.
    --           Oracle DML standard: one unit of work, one commit point.
    ------------------------------------------------------------------------
    COMMIT;
 
    ------------------------------------------------------------------------
    -- STEP 12 : Populate OUT parameters & write audit trail to DBMS_OUTPUT
    ------------------------------------------------------------------------
    x_return_status := 'S';
    x_msg_data      := 'Civil ID updated successfully.'
                       || ' Employee: '       || l_employee_number
                       || ' | Person ID: '    || TO_CHAR(l_person_id)
                       || ' | Old Civil ID: ' || l_old_civil_id
                       || ' | New Civil ID: ' || l_national_identifier
                       || ' | Expiry: '       || NVL(l_per_information1, 'Not supplied')
                       || ' | Eff From: '     || TO_CHAR(l_effective_start_date,'DD-MON-YYYY')
                       || ' | Eff To: '       || TO_CHAR(l_effective_end_date,  'DD-MON-YYYY');
 
    DBMS_OUTPUT.PUT_LINE('========================================================');
    DBMS_OUTPUT.PUT_LINE('=== UpdateEmployeeCivilId : SUCCESS');
    DBMS_OUTPUT.PUT_LINE('    Employee Number     : ' || l_employee_number);
    DBMS_OUTPUT.PUT_LINE('    Person ID           : ' || TO_CHAR(l_person_id));
    DBMS_OUTPUT.PUT_LINE('    Civil ID (old)      : ' || l_old_civil_id);
    DBMS_OUTPUT.PUT_LINE('    Civil ID (new)      : ' || l_national_identifier);
    DBMS_OUTPUT.PUT_LINE('    Expiry Date         : ' || NVL(l_per_information1,'Not supplied'));
    DBMS_OUTPUT.PUT_LINE('    Full Name           : ' || l_full_name);
    DBMS_OUTPUT.PUT_LINE('    Effective From      : ' || TO_CHAR(l_effective_start_date,'DD-MON-YYYY'));
    DBMS_OUTPUT.PUT_LINE('    Effective To        : ' || TO_CHAR(l_effective_end_date,  'DD-MON-YYYY'));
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
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'UpdateEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('=== UpdateEmployeeCivilId : ERROR (NO_DATA_FOUND) - '
                           || x_msg_data);
 
    WHEN DUP_VAL_ON_INDEX THEN
      ROLLBACK;
      x_return_status := 'E';
      x_msg_data      := 'ERR-021: Duplicate value on index - '
                         || 'a unique constraint was violated. '
                         || SQLERRM
                         || DBMS_UTILITY.format_error_backtrace;
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'UpdateEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('=== UpdateEmployeeCivilId : ERROR (DUP_VAL_ON_INDEX) - '
                           || x_msg_data);
 
    WHEN OTHERS THEN
      ROLLBACK;
      x_return_status := 'E';
      x_msg_data      := 'ERR-099: Unexpected exception in UpdateEmployeeCivilId. '
                         || SQLERRM
                         || DBMS_UTILITY.format_error_backtrace;
      FND_MSG_PUB.Add_Exc_Msg('XXOOREDO_PEOPLE_APPS_UTIL',
                               'UpdateEmployeeCivilId', x_msg_data);
      DBMS_OUTPUT.PUT_LINE('=== UpdateEmployeeCivilId : ERROR (OTHERS) - '
                           || x_msg_data);
 
  END UpdateEmployeeCivilId;
  
END XXOOREDO_PEOPLE_APPS_UTIL;