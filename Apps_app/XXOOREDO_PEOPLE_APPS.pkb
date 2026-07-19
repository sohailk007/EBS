create or replace PACKAGE BODY XXOOREDO_PEOPLE_APPS AS

  DQ CONSTANT CHAR(1) := CHR(34);
  NL CONSTANT CHAR(1) := CHR(10);

/* =========================================================================
   PROCEDURE Name :GetEmployeeProfile
   Description    : Returns Employee Profile Details as Output.
                    Supports lookup by Employee Number, Email or Username.
   Change History :                    
   ========================================================================
   Author                 Version        Dated        Details/Revision
   ========================================================================
   Lakshmi Narayanan V      1.0        08.Jan.2026    Initial Creation
   Lakshmi Narayanan V      1.1        22.Jan.2026    Changes to Validation of the Parameters provided
   Lakshmi Narayanan V      1.2        29.Jan.2026    Changes to get it onto Dataset approach
   Lakshmi Narayanan V      1.3        30.Jan.2026    Changes to Main Query to fetch records from Contacts 
   Lakshmi Narayanan V     `1.4        30.Jan.2026    Removed Profile Picture from Main Query and Created a spearate Method
                                                      Add Column Employee_id, Employee Number to the Main Query
   Prem Mohammed           `1.5        17.Feb.2026    Added new procedure GetHolidayList
   ========================================================================= */

  PROCEDURE GetEmployeeProfile (
        p_emp_num         IN VARCHAR2 DEFAULT NULL,
        p_email           IN VARCHAR2 DEFAULT NULL,
        p_username        IN VARCHAR2 DEFAULT NULL,
        x_return_status   OUT VARCHAR2,
        x_msg_data        OUT VARCHAR2,
        p_recordset       OUT SYS_REFCURSOR
      ) AS
  
      l_person_id      NUMBER;
      l_count          NUMBER;
  
      BEGIN
      x_return_status := 'S';
      x_msg_data      := NULL;
      
       -- Validation of the Parameters provided, with any one as Mandatory parameter         
      IF ((p_emp_num IS NULL) AND (p_email IS NULL) AND (p_username IS NULL)) THEN
         x_return_status := 'E';
         x_msg_data := 'Please Provide Either Employee Number and/or Email Address and/or Username';
         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","message":"' || x_msg_data || '"}');
         RETURN;       
      END IF;
  
      -- Get the PERSON_ID for the Employee Number or Email Address or User Name from the Parameter provided 
      BEGIN
      
          SELECT distinct papf.person_id
          INTO l_person_id 
          FROM per_all_people_f papf,
               fnd_user           fu
          WHERE 1=1     
          AND papf.person_id = fu.employee_id(+)
          AND SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
          AND (papf.employee_number = p_emp_num OR papf.email_address = p_email  OR fu.user_name = p_username);
          
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
           x_return_status := 'E';
           x_msg_data := 'Employee not found';
           DBMS_OUTPUT.PUT_LINE ('"Status":"ERROR"," Message ":  "' || x_msg_data);
        RETURN;
        WHEN TOO_MANY_ROWS THEN
           x_return_status := 'E';
           x_msg_data := 'Multiple employees found';
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR"," Message ":  "' || x_msg_data);
        RETURN;
      END;
  
      -- Output a formatted header
      DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
      DBMS_OUTPUT.PUT_LINE('--- List for Employee Details of - ' || p_emp_num || ' --- ');  
      DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
  
          OPEN p_recordset FOR 
                  SELECT papf.person_id employee_id, 
                         papf.employee_number,
                         papf.first_name,
                         papf.last_name,
                        (SELECT name 
                           FROM per_jobs 
                          WHERE 1=1
                            AND job_id = paaf.job_id) job_name,                       
                         (SELECT name
                            FROM hr_all_organization_units 
                           WHERE 1=1
                             AND organization_id = paaf.business_group_id) business_group,  
                          DECODE(papf.marital_status,'S','Single',
                                                     'M','Married',
                                                     'D','Divorce',
                                                     'W','Widwowed') marital_status,
                         decode(papf.sex,'M','Male','F','Female','X') gender,
                         pa.telephone_number_1 Ooredoo_Mobile_Number,
                         papf.email_address    email_address,
                         pcr.phone_number         Emergency_Contact,
                         pa.add_information13     Phone_Extension,                       
                         perps.supervisor_id      Reporting_Manager_Employee_ID,
                         perps.supervisor_name    Reporting_Manager_Employee_Name,
                         perps.supervisor_email   Reporting_Manager_Email,
                         perps.supervisor_design  Reporting_Manager_Designation,
                         nvl(papf.national_identifier,papf.attribute7) civil_id, 
                         papf.attribute20 civil_expiry_date,
                         papf.date_of_birth  dob,
                         papf.EFFECTIVE_START_DATE
                    FROM per_all_people_f         papf,     
                         per_all_assignments_f    paaf,
                         per_addresses              pa,
                        (select pcr.person_id, 
                                pph.phone_number
                           from per_contact_relationships pcr,
                                per_phones                pph
                          where 1=1
                            and pcr.person_id = pph.parent_id(+)
                            and pcr.contact_type = 'EMRG') pcr,
                        (SELECT  papf1.person_id  supervisor_id,
                                 papf1.full_name  supervisor_name,
                                 papf1.email_address supervisor_email,
                                 ppd.segment2    supervisor_design
                            FROM per_all_people_f      papf1,
                                 per_all_assignments_f paaf1,
                                 per_positions            pp,      
                                 per_position_definitions ppd                               
                           WHERE 1=1    
                             AND papf1.person_id   = paaf1.person_id
                             AND paaf1.position_id = pp.position_id
                             AND pp.position_definition_id = ppd.position_definition_id                           
                             AND TRUNC(SYSDATE) BETWEEN papf1.EFFECTIVE_START_DATE and papf1.EFFECTIVE_END_DATE
                             AND TRUNC(SYSDATE) BETWEEN paaf1.EFFECTIVE_START_DATE and paaf1.EFFECTIVE_END_DATE) perps
                    WHERE 1=1
                      AND papf.person_id      = paaf.person_id
                      AND papf.person_id      = pa.person_id
                      AND pa.primary_flag     = 'Y'
                      AND papf.person_id      = pcr.person_id(+)                   
                      AND paaf.primary_flag   = 'Y'
                      AND perps.supervisor_id = paaf.supervisor_id
                      AND trunc(sysdate) between papf.effective_start_date and papf.effective_end_date
                      AND trunc(sysdate) between paaf.effective_start_date and paaf.effective_end_date
                      AND papf.person_id = l_person_id;
  
  END GetEmployeeProfile;  

/* =========================================================================
   PROCEDURE Name : GetEmpAddresses
   Description    : Returns Employee Profile Picture as Output.
                    Supports lookup by Employee Number, Email or Username.
   Change History :                    
   ========================================================================
   Author                 Version        Dated        Details/Revision
   ========================================================================
   Lakshmi Narayanan V      1.0        30.Jan.2026    Initial Creation
   ========================================================================= */

  PROCEDURE GetEmpImg (p_emp_num           IN VARCHAR2,
                       p_email             IN VARCHAR2,
                       p_username          IN VARCHAR2,
                       x_return_status    OUT VARCHAR2,
                       x_msg_data         OUT VARCHAR2,
                       p_recordset        OUT SYS_REFCURSOR) AS 
                              
    -- Local Variables Declarations      
      l_person_id      NUMBER;
      
  BEGIN 
      --- Values Assignments of Local Variavles
      x_return_status := 'S';
      x_msg_data      := NULL;
      
      --DBMS_OUTPUT.PUT_LINE('Employee Number   :  '|| p_emp_num);    
      --DBMS_OUTPUT.PUT_LINE('Employee Email    :  '|| p_email);    
      --DBMS_OUTPUT.PUT_LINE('Employee Username :  '|| p_username);
      
      -- Validation of the Parameters provided, with any one as Mandatory parameter     
      IF ((p_emp_num IS NULL) AND (p_email IS NULL) AND (p_username IS NULL)) THEN
         x_return_status := 'E';
         x_msg_data := 'Please Provide Either Employee Number and/or Email Address and/or Username';
         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","message":"' || x_msg_data || '"}');
         RETURN;       
      END IF;
  
      -- Get the PERSON_ID for the Employee Number or Email Address or User Name from the Parameter provided 
      BEGIN
      
        SELECT distinct papf.person_id
        INTO l_person_id 
        FROM per_all_people_f papf,
             fnd_user           fu
        WHERE 1=1     
        AND papf.person_id = fu.employee_id(+)
        AND SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND (papf.employee_number = p_emp_num OR papf.email_address = p_email  OR fu.user_name = p_username);
        
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
        x_return_status := 'E';
        x_msg_data := 'Employee not found';
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR"," Message ":  "' || x_msg_data);
        RETURN;
        WHEN TOO_MANY_ROWS THEN
        x_return_status := 'E';
        x_msg_data := 'Multiple employees found';
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR"," Message ":  "' || x_msg_data);
        RETURN;
      END;
  
    -- Output a formatted header
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('--- List for Employee Profile Picture of - ' || p_emp_num || ' --- ');  
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
  
    -- Fetch Records, loop to iterate through the result set      
      OPEN p_recordset FOR
              select papf.person_id         employee_id,
                     papf.employee_number   employee_number,
                     papf.full_name         employee_fullname, 
                     pi.image               employee_image
                from per_all_people_f papf,
                     per_images       pi
               where 1=1
                 and papf.person_id = pi.parent_id
                 and trunc(sysdate) between papf.effective_start_date and papf.effective_end_date
                 and papf.person_id = l_person_id
          ;  
      
  END GetEmpImg; 

/* =========================================================================
   PROCEDURE Name : GetEmpAddresses
   Description    : Returns Employee Address Details as Output.
                    Supports lookup by Employee Number, Email or Username.
   Change History :                    
   ========================================================================
   Author                 Version        Dated        Details/Revision
   ========================================================================
   Lakshmi Narayanan V      1.0        30.Jan.2026    Initial Creation
   ========================================================================= */

  PROCEDURE GetEmpAddresses  (p_emp_num           IN VARCHAR2,
                              p_email             IN VARCHAR2,
                              p_username          IN VARCHAR2,
                              x_return_status    OUT VARCHAR2,
                              x_msg_data         OUT VARCHAR2,
                              p_recordset        OUT SYS_REFCURSOR) AS 
                              
    -- Local Variables Declarations      
      l_person_id      NUMBER;
      
  BEGIN 
      --- Values Assignments of Local Variavles
      x_return_status := 'S';
      x_msg_data      := NULL;
      
      --DBMS_OUTPUT.PUT_LINE('Employee Number   :  '|| p_emp_num);    
      --DBMS_OUTPUT.PUT_LINE('Employee Email    :  '|| p_email);    
      --DBMS_OUTPUT.PUT_LINE('Employee Username :  '|| p_username);
      
      -- Validation of the Parameters provided, with any one as Mandatory parameter     
      IF ((p_emp_num IS NULL) AND (p_email IS NULL) AND (p_username IS NULL)) THEN
         x_return_status := 'E';
         x_msg_data := 'Please Provide Either Employee Number and/or Email Address and/or Username';
         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","message":"' || x_msg_data || '"}');
         RETURN;       
      END IF;
  
      -- Get the PERSON_ID for the Employee Number or Email Address or User Name from the Parameter provided 
      BEGIN
      
        SELECT distinct papf.person_id
        INTO l_person_id 
        FROM per_all_people_f papf,
             fnd_user           fu
        WHERE 1=1     
        AND papf.person_id = fu.employee_id(+)
        AND SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND (papf.employee_number = p_emp_num OR papf.email_address = p_email  OR fu.user_name = p_username);
        
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
        x_return_status := 'E';
        x_msg_data := 'Employee not found';
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR"," Message ":  "' || x_msg_data);
        RETURN;
        WHEN TOO_MANY_ROWS THEN
        x_return_status := 'E';
        x_msg_data := 'Multiple employees found';
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR"," Message ":  "' || x_msg_data);
        RETURN;
      END;
  
    -- Output a formatted header
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('--- List for Employee Address of - ' || p_emp_num || ' --- ');  
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
  
    -- Fetch Records, loop to iterate through the result set      
      OPEN p_recordset FOR
              SELECT pa.address_id,      
       pa.region_1      AS governorate,
       pa.region_2       AS area,
       pa.region_3  AS block,
       pa.addr_attribute1           AS street,
       pa.address_line1  AS building,
       pa.address_line2  AS floor,
       pa.address_line3  AS apartment,
       pa.telephone_number_1 as mobile_no,
       pa.telephone_number_2 as phone_extension,
       pa.PRIMARY_FLAG as primary_flag

FROM   per_addresses pa
JOIN   per_all_people_f papf
       ON pa.person_id = papf.person_id
      AND SYSDATE BETWEEN papf.effective_start_date
                      AND papf.effective_end_date

WHERE  papf.employee_number = p_emp_num

ORDER BY pa.primary_flag DESC,
         pa.date_from DESC;
      
  END GetEmpAddresses; 

/* =========================================================================
   PROCEDURE Name : GetEmpDependants
   Description    : Returns Employee Dependents Details as Output.
                    Supports lookup by Employee Number, Email or Username.
   Change History :                    
   ========================================================================
   Author                 Version        Dated        Details/Revision
   ========================================================================
   Lakshmi Narayanan V      1.0        15.Jan.2026    Initial Creation
   Lakshmi Narayanan V      1.1        22.Jan.2026    Changes to Validation of the Parameters provided
   Lakshmi Narayanan V      1.2        28.Jan.2026    Changes to get it onto Dataset approach
   ========================================================================= */

  PROCEDURE GetEmpDependants_o1 (p_emp_num           IN VARCHAR2,
                              p_email             IN VARCHAR2,
                              p_username          IN VARCHAR2,
                              x_return_status    OUT VARCHAR2,
                              x_msg_data         OUT VARCHAR2,
                              p_recordset        OUT SYS_REFCURSOR) AS 
                              
    -- Local Variables Declarations      
      l_person_id      NUMBER;
      
  BEGIN 
      --- Values Assignments of Local Variavles
      x_return_status := 'S';
      x_msg_data      := NULL;
      
      --DBMS_OUTPUT.PUT_LINE('Employee Number   :  '|| p_emp_num);    
      --DBMS_OUTPUT.PUT_LINE('Employee Email    :  '|| p_email);    
      --DBMS_OUTPUT.PUT_LINE('Employee Username :  '|| p_username);
      
      -- Validation of the Parameters provided, with any one as Mandatory parameter     
      IF ((p_emp_num IS NULL) AND (p_email IS NULL) AND (p_username IS NULL)) THEN
         x_return_status := 'E';
         x_msg_data := 'Please Provide Either Employee Number and/or Email Address and/or Username';
         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","message":"' || x_msg_data || '"}');
         RETURN;       
      END IF;
  
      -- Get the PERSON_ID for the Employee Number or Email Address or User Name from the Parameter provided 
      BEGIN
      
        SELECT distinct papf.person_id
        INTO l_person_id 
        FROM per_all_people_f papf,
             fnd_user           fu
        WHERE 1=1     
        AND papf.person_id = fu.employee_id(+)
        AND SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND (papf.employee_number = p_emp_num OR papf.email_address = p_email  OR fu.user_name = p_username);
        
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
        x_return_status := 'E';
        x_msg_data := 'Employee not found';
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR"," Message ":  "' || x_msg_data);
        RETURN;
        WHEN TOO_MANY_ROWS THEN
        x_return_status := 'E';
        x_msg_data := 'Multiple employees found';
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR"," Message ":  "' || x_msg_data);
        RETURN;
      END;
  
    -- Output a formatted header
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('--- List for Employee Dependents of - ' || p_emp_num || ' --- ');  
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
  
    -- Fetch Records, loop to iterate through the result set      
      OPEN p_recordset FOR
         SELECT papf.person_id            Employee_ID, 
                papf.title                Title,
                papf.full_name            Employee_Name,
                papf.employee_number      Employee_Number,
                TO_CHAR(papf.effective_start_date,'DD-Mon-RRRR')  Employee_Start_Date,
                TO_CHAR(papf.effective_end_date,'DD-Mon-RRRR')    Employee_End_Date, 
                papf_cont.person_id                               Dependent_id,
                papf_cont.full_name                               Dependent_Name, 
                TO_CHAR(papf_cont.date_of_birth,'DD-Mon-RRRR')    Dependent_DOB, 
                hl.meaning                                        Dependent_Type,  
                decode(papf_cont.sex,'M','Male',
                          'F','Female')                           Dependent_Gender,        
                papf_cont.national_identifier                     Dependent_Civil_ID,             
                TO_CHAR(pcr.date_start,'DD-Mon-RRRR')             Dependent_Start_Date, 
                TO_CHAR(NVL(pcr.date_end,'31-DEC-4712'),'DD-Mon-RRRR') Dependent_End_Date
           FROM per_contact_relationships pcr,
                per_all_people_f         papf,
                hr_lookups                 hl,
                per_all_people_f     papf_cont 
        WHERE 1 = 1
          AND papf.person_id        = pcr.person_id
          AND pcr.contact_person_id = papf_cont.person_id  
          AND hl.lookup_type(+)     = 'CONTACT'
          AND hl.lookup_code(+)     = pcr.contact_type
          AND (papf.effective_end_date > SYSDATE) 
          AND (papf_cont.effective_end_date > SYSDATE)    
          AND papf.person_id = l_person_id
          ;  
      
  END GetEmpDependants_o1; 
  
PROCEDURE GetEmpDependants (p_emp_num           IN VARCHAR2,
                              p_email             IN VARCHAR2,
                              p_username          IN VARCHAR2,
                              x_return_status    OUT VARCHAR2,
                              x_msg_data         OUT VARCHAR2,
                              p_recordset        OUT SYS_REFCURSOR) AS 
                              
    l_person_id      NUMBER;
      
  BEGIN 
      x_return_status := 'S';
      x_msg_data      := NULL;
      
      -- Validation
      IF ((p_emp_num IS NULL) AND (p_email IS NULL) AND (p_username IS NULL)) THEN
         x_return_status := 'E';
         x_msg_data := 'Please Provide Either Employee Number and/or Email Address and/or Username';
         RETURN;       
      END IF;
  
      -- Get the PERSON_ID 
      BEGIN
        SELECT distinct papf.person_id
        INTO l_person_id 
        FROM per_all_people_f papf,
             fnd_user         fu
        WHERE 1=1     
        AND papf.person_id = fu.employee_id(+)
        AND SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND (papf.employee_number = p_emp_num OR papf.email_address = p_email  OR fu.user_name = p_username);
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_return_status := 'E';
            x_msg_data := 'Employee not found';
            RETURN;
        WHEN TOO_MANY_ROWS THEN
            x_return_status := 'E';
            x_msg_data := 'Multiple employees found';
            RETURN;
      END;
  
    -- Fetch Records
    OPEN p_recordset FOR
         SELECT papf.person_id                                Employee_ID, 
                papf.title                                    Title,
                papf.full_name                                Employee_Name,
                papf.employee_number                          Employee_Number,
                TO_CHAR(papf.effective_start_date,'DD-Mon-RRRR')  Employee_Start_Date,
                TO_CHAR(papf.effective_end_date,'DD-Mon-RRRR')    Employee_End_Date, 
                papf_cont.person_id                               Dependent_id,
                papf_cont.full_name                               Dependent_Name, 
                TO_CHAR(papf_cont.date_of_birth,'DD-Mon-RRRR')    Dependent_DOB, 
                hl.meaning                                        Dependent_Type,  
                DECODE(papf_cont.sex,'M','Male','F','Female', 'Unknown') Dependent_Gender,        
                papf_cont.national_identifier                     Dependent_Civil_ID,
                ----------------------------------------------------------------------------------
                -- Added Civil ID Expiry from pcr.cont_attribute1
                -- We convert from 'YYYY/MM/DD HH24:MI:SS' to 'DD-Mon-RRRR'
                ----------------------------------------------------------------------------------
                TO_CHAR(TO_DATE(pcr.cont_attribute1, 'YYYY/MM/DD HH24:MI:SS'), 'DD-Mon-RRRR') Dependent_Civil_ID_Expiry,
                ----------------------------------------------------------------------------------
                TO_CHAR(pcr.date_start,'DD-Mon-RRRR')              Dependent_Start_Date, 
                TO_CHAR(NVL(pcr.date_end,'31-DEC-4712'),'DD-Mon-RRRR') Dependent_End_Date
           FROM per_contact_relationships pcr,
                per_all_people_f          papf,
                hr_lookups                hl,
                per_all_people_f          papf_cont 
        WHERE papf.person_id        = pcr.person_id
          AND pcr.contact_person_id = papf_cont.person_id  
          AND hl.lookup_type(+)     = 'CONTACT'
          AND hl.lookup_code(+)     = pcr.contact_type
          AND SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
          AND SYSDATE BETWEEN papf_cont.effective_start_date AND papf_cont.effective_end_date
          AND papf.person_id = l_person_id
          and pcr.CONTACT_PERSON_ID not in (select CONTACT_PERSON_ID from per_contact_relationships where pcr.person_id = l_person_id and contact_type='EMRG');
        
      
  END GetEmpDependants;
/* =========================================================================
   PROCEDURE Name : GetEmpQual
   Description    : Returns Employee Qualifications Details as Output.
                    Supports lookup by Employee Number, Email or Username.
   Change History :                    
   ========================================================================
   Author                 Version        Dated        Details/Revision
   ========================================================================
   Lakshmi Narayanan V      1.0        15.Jan.2026    Initial Creation
   Lakshmi Narayanan V      1.1        22.Jan.2026    Changes to Validation of the Parameters provided 
   Lakshmi Narayanan V      1.2        02.Feb.2026    Changes to get it onto Dataset approach
   ========================================================================= */

  PROCEDURE GetEmpQual (p_emp_num          IN VARCHAR2,
                        p_email            IN VARCHAR2,
                        p_username         IN VARCHAR2,
                        x_return_status   OUT VARCHAR2,
                        x_msg_data        OUT VARCHAR2,
                        p_recordset        OUT SYS_REFCURSOR) AS 
    
    -- Local Variables Declarations      
    l_person_id      NUMBER; 
      
  BEGIN
    -- Enable server output to see the results in SQL Developer, SQL*Plus, etc.
    DBMS_OUTPUT.ENABLE(1000000); 
    
    x_return_status := 'S';
    x_msg_data      := NULL;
    
    DBMS_OUTPUT.PUT_LINE('Employee Number   :  '|| p_emp_num);
    
    DBMS_OUTPUT.PUT_LINE('Employee Email    :  '|| p_email);
    
    DBMS_OUTPUT.PUT_LINE('Employee Username :  '|| p_username);
    
    -- Validation of the Parameters provided, with any one as Mandatory parameter     
    IF ((p_emp_num IS NULL) AND (p_email IS NULL) AND (p_username IS NULL)) THEN
       x_return_status := 'E';
       x_msg_data := 'Please Provide Either Employee Number and/or Email Address and/or Username';
       DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","message":"' || x_msg_data || '"}');
       RETURN;       
    END IF;

    -- Get the PERSON_ID for the Employee Number or Email Address or User Name from the Parameter provided 
    BEGIN
    
      SELECT distinct papf.person_id
      INTO l_person_id 
      FROM per_all_people_f papf,
         fnd_user           fu
      WHERE 1=1     
      AND papf.person_id = fu.employee_id(+)
      AND SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
      AND (papf.employee_number = p_emp_num OR papf.email_address = p_email  OR fu.user_name = p_username);

    EXCEPTION
      WHEN NO_DATA_FOUND THEN
      x_return_status := 'E';
      x_msg_data := 'Employee not found';
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR"," Message ":  "' || x_msg_data);
      RETURN;
      WHEN TOO_MANY_ROWS THEN
      x_return_status := 'E';
      x_msg_data := 'Multiple employees found';
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR"," Message ":  "' || x_msg_data);
      RETURN;
    END;

    -- Output a formatted header
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('--- List for Employee Qualifications of - ' || p_emp_num || ' --- ');  
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');    

        -- Fetch Records, loop to iterate through the result set      
    OPEN p_recordset FOR
       SELECT papf.person_id                        Employee_ID      ,
              papf.employee_number                  Employee_Number  ,
              papf.full_name                        Employee_Name    ,
              pap.NAME                              Position_Name    ,
              ppt.user_person_type                  Employee_Type    ,
              pq.awarding_body                      Awarding_Body    ,
              pqt.NAME                              Degree_Name      ,
              pq.title                              Degree_Title     ,
              NVL(pq.grade_attained,'N/A')          Grades_Obtained  ,
              pq.awarded_date                       Degree_Awarded_date,
              to_char(pq.start_date,'DD-Mon-RRRR')  Degree_Start_Date  ,
              to_char(pq.end_date,'DD-Mon-RRRR')    Degree_End_Date
         FROM per_all_people_f            papf,
              per_all_assignments_f       pasf,
              per_all_positions            pap,
              per_person_types             ppt,
              per_qualifications_v          pq,
              per_qualification_types      pqt
        WHERE 1=1
          AND pasf.person_id           = papf.person_id
          AND papf.person_type_id      = ppt.person_type_id
          AND pap.position_id          = pasf.position_id    
          AND pq.qualification_type_id = pqt.qualification_type_id
          AND pq.person_id             = papf.person_id
          AND ppt.system_person_type IN ('EMP','APP')
          AND papf.effective_end_date  > SYSDATE
          AND pasf.effective_end_date  > SYSDATE   
          AND papf.person_id = l_person_id
        ORDER BY papf.person_id, papf.full_name
    ;
  
  END GetEmpQual;
    
PROCEDURE show_pdf(p_id IN NUMBER) AS
    l_blob   BLOB;
    l_length NUMBER;
BEGIN
    SELECT file_data INTO l_blob FROM fnd_lobs WHERE file_id = p_id;

    -- Set HTTP header for PDF
    OWA_UTIL.mime_header('application/pdf', FALSE);
    HTP.p('Content-length: ' || DBMS_LOB.getlength(l_blob));
    OWA_UTIL.http_header_close;

    -- Stream the BLOB
    WPG_DOCLOAD.download_file(l_blob);
END;

/* =========================================================================
   PROCEDURE Name : GetEmpDocument
   Description    : Returns Employee Documents attached in people screen.
                    Supports lookup by Employee Number, Email or Username.
   Change History :                    
   ========================================================================
   Author                 Version        Dated        Details/Revision
   ========================================================================
   Chand Patel                  1.0        30.Jan.2026    Initial Creation
   ========================================================================= */

  PROCEDURE GetEmpDocument (p_emp_num           IN VARCHAR2,
                       p_email             IN VARCHAR2,
                       p_username          IN VARCHAR2,
                       x_return_status    OUT VARCHAR2,
                       x_msg_data         OUT VARCHAR2,
                       p_recordset        OUT SYS_REFCURSOR) AS 
                              
    -- Local Variables Declarations      
      l_person_id      NUMBER;
      
  BEGIN 
      --- Values Assignments of Local Variavles
      x_return_status := 'S';
      x_msg_data      := NULL;
      
      --DBMS_OUTPUT.PUT_LINE('Employee Number   :  '|| p_emp_num);    
      --DBMS_OUTPUT.PUT_LINE('Employee Email    :  '|| p_email);    
      --DBMS_OUTPUT.PUT_LINE('Employee Username :  '|| p_username);
      
      -- Validation of the Parameters provided, with any one as Mandatory parameter     
      IF ((p_emp_num IS NULL) AND (p_email IS NULL) AND (p_username IS NULL)) THEN
         x_return_status := 'E';
         x_msg_data := 'Please Provide Either Employee Number and/or Email Address and/or Username';
         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","message":"' || x_msg_data || '"}');
         RETURN;       
      END IF;
  
      -- Get the PERSON_ID for the Employee Number or Email Address or User Name from the Parameter provided 
      BEGIN
      
        SELECT distinct papf.person_id
        INTO l_person_id 
        FROM per_all_people_f papf,
             fnd_user           fu
        WHERE 1=1     
        AND papf.person_id = fu.employee_id(+)
        AND SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND (papf.employee_number = p_emp_num OR papf.email_address = p_email  OR fu.user_name = p_username);
        
      EXCEPTION
        WHEN NO_DATA_FOUND THEN
        x_return_status := 'E';
        x_msg_data := 'Employee not found';
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR"," Message ":  "' || x_msg_data);
        RETURN;
        WHEN TOO_MANY_ROWS THEN
        x_return_status := 'E';
        x_msg_data := 'Multiple employees found';
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR"," Message ":  "' || x_msg_data);
        RETURN;
      END;
  
    -- Output a formatted header
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('--- List of Documents of Employee  - ' || p_emp_num || ' --- ');  
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
  
    -- Fetch Records, loop to iterate through the result set      
      OPEN p_recordset FOR
             SELECT 
    papf.person_id                      AS employee_id,
    papf.employee_number                AS employee_number,
    papf.full_name                      AS employee_full_name,
    fad.attached_document_id            AS document_id,
    fdc.user_name                       AS document_category,
    fd.file_name                        AS document_title,
    fd.file_name                        AS document_description,
    fd.file_name                        AS document_name,
    (SELECT file_data
       FROM fnd_lobs
      WHERE file_id = fd.media_id
        AND ROWNUM < 2)                 AS document
FROM per_all_people_f           papf,
     fnd_attached_documents     fad,
     fnd_documents              fd,
     fnd_lobs                   fl,
     fnd_document_categories_tl fdc
WHERE papf.person_id            = l_person_id
  AND SYSDATE BETWEEN papf.effective_start_date
                  AND papf.effective_end_date
  AND fad.pk1_value             = TO_CHAR(papf.person_id)
  AND fd.document_id            = fad.document_id
  AND fl.file_id                = fd.media_id
  AND fdc.category_id           = fad.category_id
  AND fl.language               = 'US'
  AND fdc.language              = 'US'
ORDER BY papf.employee_number,
         fad.creation_date DESC;
      
  END GetEmpDocument;
  
  
  /* =========================================================================
   PROCEDURE Name : GetHolidayList
   Description    : Returns List of Holidays from HR.PER_CALENDAR_ENTRIES.
                    Calculates duration using START_DATE and END_DATE.
                    Returns clear status and message if no records found.

   Change History :
   =========================================================================
   Author                    Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed            1.0         15.Feb.2026    Initial Creation
   ========================================================================= */

  PROCEDURE GetHolidayList (
        x_return_status   OUT VARCHAR2,
        x_msg_data        OUT VARCHAR2,
        p_recordset       OUT SYS_REFCURSOR
  ) AS
  
     -- Local Variables Declarations
     l_record_count   NUMBER;
  
  BEGIN
  
     --- Values Assignments of Local Variables
     x_return_status := 'S';
     x_msg_data      := NULL;
  
     DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
     DBMS_OUTPUT.PUT_LINE('--- Holiday List ---');
     DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
  
     -- Validation to check if Holiday records exist
     BEGIN
  
        SELECT COUNT(1)
        INTO l_record_count
        FROM HR.PER_CALENDAR_ENTRIES;
  
        IF l_record_count = 0 THEN
  
           x_return_status := 'E';
           x_msg_data := 'No Holiday Records Found';
  
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
           RETURN;
  
        END IF;
  
     EXCEPTION
  
        WHEN OTHERS THEN
  
           x_return_status := 'E';
           x_msg_data := 'Error validating Holiday Records: ' || SQLERRM;
  
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
           RETURN;
  
     END;
  
     -- Fetch Holiday Records
     OPEN p_recordset FOR
  
           SELECT
                name                        holiday_name,
                type                        holiday_type,
                start_date                  start_date,
                end_date                    end_date,
                (NVL(end_date, start_date) - start_date) + 1 duration,
                description
            FROM
                HR.PER_CALENDAR_ENTRIES
            /* WHERE
                start_date >= TRUNC(SYSDATE, 'YEAR')
                AND start_date < ADD_MONTHS(TRUNC(SYSDATE, 'YEAR'), 12) */
            ORDER BY
                start_date;
  
     DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"Holiday Records Retrieved Successfully"}');
  
  EXCEPTION
  
     WHEN OTHERS THEN
  
        x_return_status := 'E';
        x_msg_data := 'Error in GetHolidayList: ' || SQLERRM;
  
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
        RETURN;
  
  END GetHolidayList;
  
  
  
  /* =========================================================================
   PROCEDURE Name : GetEmployeeProbationPeriod
   Description    : Returns Employee Probation Details.
                    Supports lookup by Employee Number, Email Address,
                    or Username.

   Change History :
   =========================================================================
   Author                    Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed            1.0         18.Feb.2026    Initial Creation
   ========================================================================= */

  PROCEDURE GetEmployeeProbationPeriod (
                                         p_emp_num        IN VARCHAR2,
                                         p_email          IN VARCHAR2,
                                         p_username       IN VARCHAR2,
                                         x_return_status  OUT VARCHAR2,
                                         x_msg_data       OUT VARCHAR2,
                                         p_recordset      OUT SYS_REFCURSOR
                                       ) AS

     ------------------------------------------------------------------------
     -- Local Variables Declarations
     ------------------------------------------------------------------------

     l_person_id     NUMBER;
     l_exists_count  NUMBER;

  BEGIN

     ------------------------------------------------------------------------
     -- Values Assignments of Output Variables
     ------------------------------------------------------------------------

     x_return_status := 'S';
     x_msg_data      := NULL;

     DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
     DBMS_OUTPUT.PUT_LINE('--- Employee Probation Details ---');
     DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');


     ------------------------------------------------------------------------
     -- Validation of Input Parameters
     ------------------------------------------------------------------------

     IF (p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL) THEN

        x_return_status := 'E';

        x_msg_data := 'Please Provide Employee Number or Email Address or Username';

        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

        RETURN;

     END IF;


     ------------------------------------------------------------------------
     -- Get PERSON_ID of Employee
     ------------------------------------------------------------------------

     BEGIN

        SELECT DISTINCT papf.person_id
        INTO l_person_id
        FROM per_all_people_f papf,
             fnd_user fu
        WHERE papf.person_id = fu.employee_id(+)
        AND SYSDATE BETWEEN papf.effective_start_date
                        AND papf.effective_end_date
        AND (
               papf.employee_number = p_emp_num
            OR UPPER(papf.email_address) = UPPER(p_email)
            OR fu.user_name = p_username
            );

     EXCEPTION

        WHEN NO_DATA_FOUND THEN

           x_return_status := 'E';

           x_msg_data := 'Employee not found';

           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

           RETURN;

        WHEN TOO_MANY_ROWS THEN

           x_return_status := 'E';

           x_msg_data := 'Multiple Employees found';

           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

           RETURN;

        WHEN OTHERS THEN

           x_return_status := 'E';

           x_msg_data := 'Error validating Employee: ' || SQLERRM;

           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

           RETURN;

     END;


     ------------------------------------------------------------------------
     -- Validate Probation Details Exists
     ------------------------------------------------------------------------

     BEGIN

        SELECT COUNT(1)
        INTO l_exists_count
        FROM per_all_assignments_f assign
        WHERE assign.person_id = l_person_id
        AND assign.primary_flag = 'Y'
        AND SYSDATE BETWEEN assign.effective_start_date
                        AND assign.effective_end_date;

        IF l_exists_count = 0 THEN

           x_return_status := 'E';

           x_msg_data := 'Probation Details not found';

           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

           RETURN;

        END IF;

     EXCEPTION

        WHEN OTHERS THEN

           x_return_status := 'E';

           x_msg_data := 'Error validating Probation Details: ' || SQLERRM;

           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

           RETURN;

     END;


     ------------------------------------------------------------------------
     -- Fetch Employee Probation Details
     ------------------------------------------------------------------------

     OPEN p_recordset FOR

        SELECT emp.person_id         employee_id,

           emp.employee_number         employee_number,

           emp.full_name               employee_name,

           assign.effective_start_date probation_start_date,

           assign.effective_end_date   probation_end_date,

           mgr.employee_number         reporting_manager_number,

           mgr.full_name               reporting_manager_name

        FROM per_all_people_f emp,
             per_all_assignments_f assign,
             per_all_people_f mgr

        WHERE emp.person_id = assign.person_id

        AND assign.supervisor_id = mgr.person_id(+)

        AND emp.person_id = l_person_id

        AND assign.primary_flag = 'Y'

        AND SYSDATE BETWEEN emp.effective_start_date
                        AND emp.effective_end_date

        AND SYSDATE BETWEEN assign.effective_start_date
                        AND assign.effective_end_date

        AND SYSDATE BETWEEN mgr.effective_start_date(+)
                        AND mgr.effective_end_date(+)

        ORDER BY emp.employee_number;


     DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"Probation Details Retrieved Successfully"}');


  EXCEPTION

     ------------------------------------------------------------------------
     -- WHEN OTHERS
     ------------------------------------------------------------------------

     WHEN OTHERS THEN

        x_return_status := 'E';

        x_msg_data := 'Error in GetEmployeeProbationPeriod: ' || SQLERRM;

        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

        RETURN;

  END GetEmployeeProbationPeriod;



/* =========================================================================
   PROCEDURE Name : GetDocumentDetails
   Description    : Returns Employee Document Details including document BLOB
                    from Oracle Apps tables. Supports lookup by Employee
                    Number, Email Address, or Username.

   Change History :
   =========================================================================
   Author                    Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed            1.0         17.Feb.2026    Initial Creation
   ========================================================================= */

PROCEDURE GetDocumentDetails_o1 (
                               p_emp_num        IN VARCHAR2,
                               p_email          IN VARCHAR2,
                               p_username       IN VARCHAR2,
                               p_document_id    IN NUMBER,
                               x_return_status  OUT VARCHAR2,
                               x_msg_data       OUT VARCHAR2,
                               p_recordset      OUT SYS_REFCURSOR
                             ) AS

   ------------------------------------------------------------------------
   -- Local Variables Declarations
   ------------------------------------------------------------------------

   l_person_id     NUMBER;
   l_exists_count  NUMBER;

BEGIN

   ------------------------------------------------------------------------
   -- Values Assignments of Output Variables
   ------------------------------------------------------------------------

   x_return_status := 'S';
   x_msg_data      := NULL;

   DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
   DBMS_OUTPUT.PUT_LINE('--- Employee Document Details ---');
   DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');


   ------------------------------------------------------------------------
   -- Validation of Mandatory Parameters
   ------------------------------------------------------------------------

   IF p_document_id IS NULL THEN

      x_return_status := 'E';

      x_msg_data := 'Please Provide Document ID';

      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

      RETURN;

   END IF;


   IF (p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL) THEN

      x_return_status := 'E';

      x_msg_data := 'Please Provide Employee Number or Email Address or Username';

      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

      RETURN;

   END IF;


   ------------------------------------------------------------------------
   -- Get PERSON_ID of Employee
   ------------------------------------------------------------------------

   BEGIN

      SELECT DISTINCT papf.person_id
      INTO l_person_id
      FROM per_all_people_f papf,
           fnd_user fu
      WHERE papf.person_id = fu.employee_id(+)
      AND SYSDATE BETWEEN papf.effective_start_date
                      AND papf.effective_end_date
      AND (
             papf.employee_number = p_emp_num
          OR UPPER(papf.email_address) = UPPER(p_email)
          OR fu.user_name = p_username
          );

   EXCEPTION

      WHEN NO_DATA_FOUND THEN

         x_return_status := 'E';

         x_msg_data := 'Employee not found';

         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

         RETURN;

      WHEN TOO_MANY_ROWS THEN

         x_return_status := 'E';

         x_msg_data := 'Multiple Employees found';

         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

         RETURN;

      WHEN OTHERS THEN

         x_return_status := 'E';

         x_msg_data := 'Error validating Employee: ' || SQLERRM;

         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

         RETURN;

   END;


   ------------------------------------------------------------------------
   -- Validate Document Exists
   ------------------------------------------------------------------------

   BEGIN

      SELECT COUNT(1)
      INTO l_exists_count
      FROM fnd_attached_documents fad
      WHERE fad.pk1_value = TO_CHAR(l_person_id)
      AND fad.document_id = p_document_id;

      IF l_exists_count = 0 THEN

         x_return_status := 'E';

         x_msg_data := 'Document not found for the Employee';

         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

         RETURN;

      END IF;

   EXCEPTION

      WHEN OTHERS THEN

         x_return_status := 'E';

         x_msg_data := 'Error validating Document Details: ' || SQLERRM;

         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

         RETURN;

   END;


   ------------------------------------------------------------------------
   -- Fetch Document Details
   ------------------------------------------------------------------------

   OPEN p_recordset FOR

      SELECT  

         papf.person_id             employee_id,

         papf.employee_number       employee_number,

         papf.full_name             employee_name,

         fad.document_id            document_id,

         fdc.user_name              category_name,

         fd.file_name               document_name,

         fl.file_content_type       mime_type,

         fl.file_data               file_data

      FROM per_all_people_f papf,

           fnd_attached_documents fad,

           fnd_documents fd,

           fnd_lobs fl,

           fnd_document_categories_tl fdc

      WHERE papf.person_id = l_person_id

      AND fad.pk1_value = TO_CHAR(papf.person_id)

      AND fd.document_id = fad.document_id

      AND fl.file_id = fd.media_id

      AND fdc.category_id = fad.category_id

      AND fad.document_id = p_document_id
      
      AND fl.language = 'US'
      AND fdc.language = 'US'

      AND SYSDATE BETWEEN papf.effective_start_date
                      AND papf.effective_end_date
      
      ORDER BY papf.employee_number,
               fad.creation_date DESC;


   DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"Document Details Retrieved Successfully"}');


EXCEPTION

   ------------------------------------------------------------------------
   -- WHEN OTHERS
   ------------------------------------------------------------------------

   WHEN OTHERS THEN

      x_return_status := 'E';

      x_msg_data := 'Error in GetDocumentDetails: ' || SQLERRM;

      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

      RETURN;

END GetDocumentDetails_o1;
  
PROCEDURE GetDocumentDetails (
    p_emp_num        IN VARCHAR2,
    p_email          IN VARCHAR2,
    p_username       IN VARCHAR2,
    p_document_id    IN NUMBER,   -- This matches the attached_document_id from GetEmpDocument
    x_return_status  OUT VARCHAR2,
    x_msg_data       OUT VARCHAR2,
    p_recordset      OUT SYS_REFCURSOR
) AS
    ------------------------------------------------------------------------
    -- Local Variables Declarations
    ------------------------------------------------------------------------
    l_person_id     NUMBER;
    l_exists_count  NUMBER;

BEGIN
    ------------------------------------------------------------------------
    -- Values Assignments of Output Variables
    ------------------------------------------------------------------------
    x_return_status := 'S';
    x_msg_data      := NULL;

    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('--- Employee Document Details ---');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');

    ------------------------------------------------------------------------
    -- Validation of Mandatory Parameters
    ------------------------------------------------------------------------
    IF p_document_id IS NULL THEN
        x_return_status := 'E';
        x_msg_data := 'Please Provide Document ID';
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
        RETURN;
    END IF;

    IF (p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL) THEN
        x_return_status := 'E';
        x_msg_data := 'Please Provide Employee Number or Email Address or Username';
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
        RETURN;
    END IF;

    ------------------------------------------------------------------------
    -- Get PERSON_ID of Employee
    ------------------------------------------------------------------------
    BEGIN
        SELECT DISTINCT papf.person_id
        INTO l_person_id
        FROM per_all_people_f papf,
             fnd_user fu
        WHERE papf.person_id = fu.employee_id(+)
        AND SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND (
               papf.employee_number = p_emp_num
            OR UPPER(papf.email_address) = UPPER(p_email)
            OR fu.user_name = p_username
            );
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_return_status := 'E';
            x_msg_data := 'Employee not found';
            DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
            RETURN;
        WHEN TOO_MANY_ROWS THEN
            x_return_status := 'E';
            x_msg_data := 'Multiple Employees found';
            DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
            RETURN;
        WHEN OTHERS THEN
            x_return_status := 'E';
            x_msg_data := 'Error validating Employee: ' || SQLERRM;
            DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
            RETURN;
    END;

    ------------------------------------------------------------------------
    -- Validate Document Exists for this Person
    ------------------------------------------------------------------------
    BEGIN
        SELECT COUNT(1)
        INTO l_exists_count
        FROM fnd_attached_documents fad
        WHERE TRIM(fad.pk1_value) = TO_CHAR(l_person_id)
        AND fad.attached_document_id = p_document_id; -- FIXED: Using attached_document_id

        IF l_exists_count = 0 THEN
            x_return_status := 'E';
            x_msg_data := 'Document not found for the Employee';
            DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
            RETURN;
        END IF;
    EXCEPTION
        WHEN OTHERS THEN
            x_return_status := 'E';
            x_msg_data := 'Error validating Document Details: ' || SQLERRM;
            DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
            RETURN;
    END;

    ------------------------------------------------------------------------
    -- Fetch Document Details
    ------------------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT  
            papf.person_id             employee_id,
            papf.employee_number       employee_number,
            papf.full_name             employee_name,
            fad.attached_document_id   document_id, -- FIXED: Returns consistent link ID
            fdc.user_name              category_name,
            fd.file_name               document_name,
            fl.file_content_type       mime_type,
            fl.file_data               file_data
        FROM per_all_people_f          papf,
             fnd_attached_documents    fad,
             fnd_documents             fd,
             fnd_lobs                  fl,
             fnd_document_categories_tl fdc
        WHERE papf.person_id = l_person_id
        AND TRIM(fad.pk1_value) = TO_CHAR(papf.person_id)
        AND fd.document_id = fad.document_id
        AND fl.file_id = fd.media_id
        AND fdc.category_id = fad.category_id
        AND fad.attached_document_id = p_document_id -- FIXED: Filtering by link ID
        AND fl.language = 'US'
        AND fdc.language = 'US'
        AND SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date;

    DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"Document Details Retrieved Successfully"}');

EXCEPTION
    WHEN OTHERS THEN
        x_return_status := 'E';
        x_msg_data := 'Error in GetDocumentDetails: ' || SQLERRM;
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
END GetDocumentDetails; 

PROCEDURE UploadEmpDocument (
        p_emp_num          IN VARCHAR2,
        p_email            IN VARCHAR2,
        p_username         IN VARCHAR2,
        p_category_name    IN VARCHAR2,
        p_file_name        IN VARCHAR2,
        p_mime_type        IN VARCHAR2,
        p_file_data        IN BLOB,
        x_return_status   OUT VARCHAR2,
        x_msg_data        OUT VARCHAR2,
        x_document_id     OUT NUMBER
    ) AS
        -- Local variables to secure details for registration
        l_person_id              NUMBER;
        l_fnd_user_id            NUMBER;
        l_category_id            NUMBER;
        l_datatype_id            NUMBER;
        l_media_id               NUMBER;
        l_document_id            NUMBER;
        l_attached_document_id   NUMBER;
        l_seq_num                NUMBER;
    BEGIN
        ------------------------------------------------------------------------
        -- Initialize outputs
        ------------------------------------------------------------------------
        x_return_status := 'S';
        x_msg_data      := NULL;
        x_document_id   := NULL;

        DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
        DBMS_OUTPUT.PUT_LINE('--- Employee Document Upload ---');
        DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');

        ------------------------------------------------------------------------
        -- Validation of mandatory inputs
        ------------------------------------------------------------------------
        IF p_category_name IS NULL THEN
            x_return_status := 'E';
            x_msg_data := 'Mandatory Parameter Missing: Category Name';
            DBMS_OUTPUT.PUT_LINE('{"Status":"ERROR","Message":"' || x_msg_data || '"}');
            RETURN;
        END IF;

        IF p_file_name IS NULL OR p_mime_type IS NULL OR p_file_data IS NULL THEN
            x_return_status := 'E';
            x_msg_data := 'Mandatory File Parameters Missing (File Name, MIME Type, or File Binary Data)';
            DBMS_OUTPUT.PUT_LINE('{"Status":"ERROR","Message":"' || x_msg_data || '"}');
            RETURN;
        END IF;

        IF (p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL) THEN
            x_return_status := 'E';
            x_msg_data := 'Mandatory Parameter Missing: Please Provide Employee Number or Email Address or Username';
            DBMS_OUTPUT.PUT_LINE('{"Status":"ERROR","Message":"' || x_msg_data || '"}');
            RETURN;
        END IF;

        ------------------------------------------------------------------------
        -- Validate and get Employee details (person_id)
        ------------------------------------------------------------------------
        BEGIN
            SELECT DISTINCT papf.person_id
            INTO l_person_id
            FROM per_all_people_f papf,
                 fnd_user fu
            WHERE papf.person_id = fu.employee_id(+)
            AND SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
            AND (
                   papf.employee_number = p_emp_num
                OR UPPER(papf.email_address) = UPPER(p_email)
                OR fu.user_name = p_username
                );
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                x_return_status := 'E';
                x_msg_data := 'Employee not found for provided parameters';
                DBMS_OUTPUT.PUT_LINE('{"Status":"ERROR","Message":"' || x_msg_data || '"}');
                RETURN;
            WHEN TOO_MANY_ROWS THEN
                x_return_status := 'E';
                x_msg_data := 'Ambiguity: Multiple Employees found';
                DBMS_OUTPUT.PUT_LINE('{"Status":"ERROR","Message":"' || x_msg_data || '"}');
                RETURN;
            WHEN OTHERS THEN
                x_return_status := 'E';
                x_msg_data := 'Error locating Employee: ' || SQLERRM;
                DBMS_OUTPUT.PUT_LINE('{"Status":"ERROR","Message":"' || x_msg_data || '"}');
                RETURN;
        END;

        ------------------------------------------------------------------------
        -- Resolve Oracle EBS User ID (FND USER) for auditor columns
        ------------------------------------------------------------------------
        BEGIN
            IF p_username IS NOT NULL THEN
                SELECT user_id INTO l_fnd_user_id
                FROM fnd_user
                WHERE UPPER(user_name) = UPPER(p_username);
            ELSE
                SELECT MIN(user_id) INTO l_fnd_user_id
                FROM fnd_user
                WHERE employee_id = l_person_id;
                
                IF l_fnd_user_id IS NULL THEN
                    l_fnd_user_id := -1; -- Default to GUEST / Anonymous User
                END IF;
            END IF;
        EXCEPTION
            WHEN OTHERS THEN
                l_fnd_user_id := -1; -- Fallback on exception
        END;

        ------------------------------------------------------------------------
        -- Validate and fetch EBS Document Category details
        ------------------------------------------------------------------------
        BEGIN
            SELECT category_id
            INTO l_category_id
            FROM fnd_document_categories_tl
            WHERE UPPER(user_name) = UPPER(p_category_name)
            AND language = 'US'
            AND ROWNUM = 1;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                -- Try falling back to code/name field lookup
                BEGIN
                    SELECT category_id
                    INTO l_category_id
                    FROM fnd_document_categories
                    WHERE UPPER(name) = UPPER(p_category_name)
                    AND ROWNUM = 1;
                EXCEPTION
                    WHEN NO_DATA_FOUND THEN
                        x_return_status := 'E';
                        x_msg_data := 'Document Category not registered in standard EBS config: ' || p_category_name;
                        DBMS_OUTPUT.PUT_LINE('{"Status":"ERROR","Message":"' || x_msg_data || '"}');
                        RETURN;
                END;
        END;

        ------------------------------------------------------------------------
        -- Resolve Attachment Data Type ID for 'FILE' structures
        ------------------------------------------------------------------------
        BEGIN
            SELECT datatype_id
            INTO l_datatype_id
            FROM fnd_document_datatypes
            WHERE name = 'FILE'
            AND ROWNUM = 1;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                l_datatype_id := 6; -- Typical default value in AOL architectures
        END;

        ------------------------------------------------------------------------
        -- Generate Sequence Values and Sequencing Priority
        ------------------------------------------------------------------------
        BEGIN
            SELECT fnd_lobs_s.NEXTVAL INTO l_media_id FROM dual;
            SELECT fnd_documents_s.NEXTVAL INTO l_document_id FROM dual;
            SELECT fnd_attached_documents_s.NEXTVAL INTO l_attached_document_id FROM dual;
            
            -- Keep attachments sequentially ordered
            SELECT NVL(MAX(seq_num), 0) + 10
            INTO l_seq_num
            FROM fnd_attached_documents
            WHERE entity_name = 'PER_PEOPLE'
            AND pk1_value = TO_CHAR(l_person_id);
        EXCEPTION
            WHEN OTHERS THEN
                x_return_status := 'E';
                x_msg_data := 'Failed to generate required attachment identifiers: ' || SQLERRM;
                DBMS_OUTPUT.PUT_LINE('{"Status":"ERROR","Message":"' || x_msg_data || '"}');
                RETURN;
        END;

        ------------------------------------------------------------------------
        -- EXECUTE INSERTS: Atomic Transaction into Oracle EBS AOL Tables
        ------------------------------------------------------------------------
        BEGIN
            -- 1. Insert file contents into the core repository
            INSERT INTO fnd_lobs (
                file_id,
                file_name,
                file_content_type,
                upload_date,
                expiration_date,
                program_name,
                program_tag,
                file_data,
                language,
                oracle_charset,
                file_format
            ) VALUES (
                l_media_id,
                p_file_name,
                p_mime_type,
                SYSDATE,
                NULL,
                'FNDATTCH',
                NULL,
                p_file_data,
                'US',
                'UTF8',
                'binary'
            );

            -- 2. Create document record entry (FIXED: Populated file_name column)
            INSERT INTO fnd_documents (
                document_id,
                creation_date,
                created_by,
                last_update_date,
                last_updated_by,
                last_update_login,
                datatype_id,
                category_id,
                security_type,
                security_id,
                publish_flag,
                storage_type,
                usage_type,
                start_date_active,
                media_id,
                file_name
            ) VALUES (
                l_document_id,
                SYSDATE,
                l_fnd_user_id,
                SYSDATE,
                l_fnd_user_id,
                -1,
                l_datatype_id,
                l_category_id,
                4, -- Security Category: None
                NULL,
                'Y',
                1, -- Storage Category: Database (FND_LOBS)
                'O', -- Usage Type: One-Time (standard for custom web portal files)
                SYSDATE,
                l_media_id,
                p_file_name
            );

            -- 3. Register Translations for active localized environments
            INSERT INTO fnd_documents_tl (
                document_id,
                language,
                source_lang,
                creation_date,
                created_by,
                last_update_date,
                last_updated_by,
                last_update_login,
                description,
                title
            )
            SELECT 
                l_document_id,
                l.language_code,
                'US',
                SYSDATE,
                l_fnd_user_id,
                SYSDATE,
                l_fnd_user_id,
                -1,
                p_file_name,
                p_file_name
            FROM fnd_languages l
            WHERE l.installed_flag IN ('I', 'B');

            -- 4. Establish linkage mapping to Employee ('PER_PEOPLE')
            INSERT INTO fnd_attached_documents (
                attached_document_id,
                document_id,
                creation_date,
                created_by,
                last_update_date,
                last_updated_by,
                last_update_login,
                seq_num,
                entity_name,
                pk1_value,
                automatically_added_flag,
                category_id
            ) VALUES (
                l_attached_document_id,
                l_document_id,
                SYSDATE,
                l_fnd_user_id,
                SYSDATE,
                l_fnd_user_id,
                -1,
                l_seq_num,
                'PER_PEOPLE', -- Maps standard EBS core HR Employee entity
                TO_CHAR(l_person_id),
                'N',
                l_category_id
            );

            -- Assign return variable to output
            x_document_id := l_attached_document_id;
            
            DBMS_OUTPUT.PUT_LINE('{"Status":"SUCCESS","Message":"Document Attached Successfully","DocumentID":' || l_attached_document_id || '}');

        EXCEPTION
            WHEN OTHERS THEN
                ROLLBACK;
                x_return_status := 'E';
                x_msg_data := 'Internal DML execution failure during upload steps: ' || SQLERRM;
                DBMS_OUTPUT.PUT_LINE('{"Status":"ERROR","Message":"' || x_msg_data || '"}');
                RETURN;
            END;

    EXCEPTION
        WHEN OTHERS THEN
            x_return_status := 'E';
            x_msg_data := 'Fatal exception in UploadDocument: ' || SQLERRM;
            DBMS_OUTPUT.PUT_LINE('{"Status":"ERROR","Message":"' || x_msg_data || '"}');
    END UploadEmpDocument;
  
/* =========================================================================
   PROCEDURE Name : getOrganizationStructure
   Description    : Returns Employee's upward hierarchy (to CEO) and 
                    downward hierarchy (2 levels of reportees).

   Change History :
   =========================================================================
   Author                Version          Dated          Details/Revision
   =========================================================================
   Prem Mohammed          1.0          18.Feb.2026    Initial Creation
   Prem Mohammed          1.3          02.Apr.2026    Formatted cursor output
   ========================================================================= */

  PROCEDURE getOrganizationStructure (
                                       p_emp_num        IN VARCHAR2,
                                       p_email          IN VARCHAR2,
                                       p_username       IN VARCHAR2,
                                       x_return_status  OUT VARCHAR2,
                                       x_msg_data       OUT VARCHAR2,
                                       p_recordset      OUT SYS_REFCURSOR
                                     ) AS
  
     l_person_id     NUMBER;
  
  BEGIN
  
     x_return_status := 'S';
     x_msg_data      := NULL;
  
     ------------------------------------------------------------------------
     -- Validation & Get PERSON_ID
     ------------------------------------------------------------------------
     IF (p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL) THEN
        x_return_status := 'E';
        x_msg_data := 'Please Provide Employee Number, Email, or Username';
        RETURN;
     END IF;
  
     BEGIN
        SELECT DISTINCT papf.person_id
        INTO l_person_id
        FROM per_all_people_f papf,
             fnd_user fu
        WHERE papf.person_id = fu.employee_id(+)
        AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND (papf.employee_number = p_emp_num OR papf.email_address = p_email OR fu.user_name = p_username);
     EXCEPTION
        WHEN NO_DATA_FOUND THEN
           x_return_status := 'E';
           x_msg_data := 'Employee not found';
           RETURN;
        WHEN TOO_MANY_ROWS THEN
           x_return_status := 'E';
           x_msg_data := 'Multiple Employees found';
           RETURN;
     END;

     ------------------------------------------------------------------------
     -- Fetch Combined Hierarchy in requested format
     ------------------------------------------------------------------------
     OPEN p_recordset FOR
        WITH curr_asg AS (
           SELECT person_id, supervisor_id, job_id, organization_id
           FROM per_all_assignments_f
           WHERE primary_flag = 'Y' AND assignment_type = 'E'
           AND TRUNC(SYSDATE) BETWEEN effective_start_date AND effective_end_date
        ),
        curr_emp AS (
           SELECT person_id, employee_number, full_name
           FROM per_all_people_f
           WHERE TRUNC(SYSDATE) BETWEEN effective_start_date AND effective_end_date
        ),
        combined_data AS (
            -- PART 1: Upward Hierarchy (Employee to CEO)
            SELECT 
               (LEVEL * -1) as sort_order,
               emp.person_id,
               emp.employee_number,
               emp.full_name,
               job.name as designation,
               org.name as department
            FROM curr_asg asg
            JOIN curr_emp emp ON emp.person_id = asg.person_id
            LEFT JOIN per_jobs job ON job.job_id = asg.job_id
            LEFT JOIN hr_all_organization_units org ON org.organization_id = asg.organization_id
            START WITH asg.person_id = l_person_id
            CONNECT BY PRIOR asg.supervisor_id = asg.person_id
            
            UNION ALL

            -- PART 2: Downward Hierarchy (2 Levels)
            SELECT 
               LEVEL as sort_order,
               emp.person_id,
               emp.employee_number,
               emp.full_name,
               job.name as designation,
               org.name as department
            FROM curr_asg asg
            JOIN curr_emp emp ON emp.person_id = asg.person_id
            LEFT JOIN per_jobs job ON job.job_id = asg.job_id
            LEFT JOIN hr_all_organization_units org ON org.organization_id = asg.organization_id
            WHERE LEVEL <= 2
            START WITH asg.supervisor_id = l_person_id
            CONNECT BY PRIOR asg.person_id = asg.supervisor_id AND LEVEL <= 2
        )
        SELECT 
           DENSE_RANK() OVER (ORDER BY sort_order ASC) as hierarchy_level,
           person_id        as employee_id,
           employee_number,
           full_name        as employee_name,
           designation,
           department
        FROM combined_data
        ORDER BY sort_order ASC;

     x_msg_data := 'Hierarchy generated successfully';

  EXCEPTION
     WHEN OTHERS THEN
        x_return_status := 'E';
        x_msg_data := SQLERRM;
  END getOrganizationStructure;


  /* =========================================================================
   PROCEDURE Name : GetEmployeeCoordinator
   Description    : Fetch Employee and Coordinator Details (Enhanced Output)

   Change History :
   =========================================================================
   Author                    Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed            2.0         24.Feb.2026    Query Enhanced
   ========================================================================= */

PROCEDURE GetEmployeeCoordinator (
                                    p_emp_num       IN VARCHAR2,
                                    p_email         IN VARCHAR2,
                                    p_username      IN VARCHAR2,                                    
                                    x_return_status OUT VARCHAR2,
                                    x_msg_data      OUT VARCHAR2,
                                    p_recordset      OUT SYS_REFCURSOR
                                 ) AS


   ------------------------------------------------------------------------
   -- Local Variables
   ------------------------------------------------------------------------

   l_person_id NUMBER;


BEGIN

   ------------------------------------------------------------------------
   -- Assign Output Variables
   ------------------------------------------------------------------------

   x_return_status := 'S';
   x_msg_data      := NULL;

   DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
   DBMS_OUTPUT.PUT_LINE('--- Get Employee Coordinator (Enhanced) ---');
   DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');


   ------------------------------------------------------------------------
   -- Validate Input Parameters
   ------------------------------------------------------------------------

   IF (p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL) THEN

      x_return_status := 'E';
      x_msg_data := 'Please Provide Employee Number or Email or Username';

      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
      RETURN;

   END IF;


   ------------------------------------------------------------------------
   -- Get PERSON_ID
   ------------------------------------------------------------------------

   BEGIN

      SELECT DISTINCT papf.person_id
      INTO l_person_id
      FROM per_all_people_f papf,
           fnd_user fu
      WHERE papf.person_id = fu.employee_id(+)
      AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date
                             AND papf.effective_end_date
      AND (
             papf.employee_number = p_emp_num
          OR UPPER(papf.email_address) = UPPER(p_email)
          OR fu.user_name = p_username
          );

   EXCEPTION

      WHEN NO_DATA_FOUND THEN
         x_return_status := 'E';
         x_msg_data := 'Employee not found';

         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
         RETURN;

      WHEN TOO_MANY_ROWS THEN
         x_return_status := 'E';
         x_msg_data := 'Multiple Employees found';

         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
         RETURN;

      WHEN OTHERS THEN
         x_return_status := 'E';
         x_msg_data := 'Error fetching employee: ' || SQLERRM;

         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
         RETURN;

   END;


   ------------------------------------------------------------------------
   -- Open Cursor for Coordinator Details (Enhanced Query)
   ------------------------------------------------------------------------

   OPEN p_recordset FOR

      SELECT 
    papf.person_id                          AS employee_id,
    papf.employee_number                    AS employee_number,
    papf.full_name                          AS employee_name,
    papf.email_address                      AS employee_email,

    haou.attribute2                         AS coordinator_number,
    papf2.full_name                         AS coordinator_name,

    addr.telephone_number_3                 AS coordinator_email,
    addr.telephone_number_1                 AS coordinator_phone,

    papf2.current_employee_flag             AS coordinator_status

FROM per_all_people_f papf

JOIN per_all_assignments_f paaf
  ON papf.person_id = paaf.person_id

JOIN hr_organization_units haou
  ON paaf.organization_id = haou.organization_id

LEFT JOIN per_all_people_f papf2
  ON LTRIM(papf2.employee_number, '0') = LTRIM(haou.attribute2, '0')
 AND SYSDATE BETWEEN papf2.effective_start_date
                 AND papf2.effective_end_date

LEFT JOIN per_addresses addr
  ON addr.person_id = papf2.person_id
 AND addr.primary_flag = 'Y'

WHERE papf.person_id = l_person_id
  AND paaf.primary_flag = 'Y'
  AND paaf.assignment_type = 'E'
  AND SYSDATE BETWEEN papf.effective_start_date
                  AND papf.effective_end_date
  AND SYSDATE BETWEEN paaf.effective_start_date
                  AND paaf.effective_end_date;


   ------------------------------------------------------------------------
   -- Success Message
   ------------------------------------------------------------------------

   DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"Coordinator fetched successfully"}');


EXCEPTION

   ------------------------------------------------------------------------
   -- Exception Handling
   ------------------------------------------------------------------------

   WHEN OTHERS THEN

      x_return_status := 'E';
      x_msg_data := 'Error in GetEmployeeCoordinator: ' || SQLERRM;

      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');

      RETURN;

END GetEmployeeCoordinator;



/* =========================================================================
   PROCEDURE Name : GetLeaveBalance
   Description    : Returns Employee Leave Balance Details including
                    available balance and already taken leave.

   Change History :
   =========================================================================
   Author                    Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed            1.0         21.Feb.2026    Initial Creation
   ========================================================================= */



PROCEDURE GetLeaveBalance (
                            p_emp_num        IN VARCHAR2,
                            p_email          IN VARCHAR2,
                            p_username       IN VARCHAR2,
                            x_return_status  OUT VARCHAR2,
                            x_msg_data       OUT VARCHAR2,
                            p_recordset      OUT SYS_REFCURSOR
                          ) AS

   l_person_id     NUMBER;
   l_accrual_table PER_ACCRUAL_BALANCE_TABLE_TYPE;

BEGIN

   x_return_status := 'S';
   x_msg_data      := NULL;

   ------------------------------------------------------------------------
   -- Get PERSON_ID of Employee
   ------------------------------------------------------------------------

   BEGIN

      SELECT DISTINCT papf.person_id
      INTO l_person_id
      FROM per_all_people_f papf,
           fnd_user fu
      WHERE papf.person_id = fu.employee_id(+)
      AND SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
      AND (
             papf.employee_number = p_emp_num
          OR UPPER(papf.email_address) = UPPER(p_email)
          OR fu.user_name = p_username
          );

   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         x_return_status := 'E';
         x_msg_data := 'Employee not found';
         RETURN;
      WHEN TOO_MANY_ROWS THEN
         x_return_status := 'E';
         x_msg_data := 'Multiple Employees found';
         RETURN;
      WHEN OTHERS THEN
         x_return_status := 'E';
         x_msg_data := 'Error validating Employee: ' || SQLERRM;
         RETURN;
   END;

   ------------------------------------------------------------------------
   -- Call GET_ACCRUAL_BALANCES
   ------------------------------------------------------------------------

   PER_DISPLAY_ACCRUAL_BALANCE.GET_ACCRUAL_BALANCES(
      p_resource_id           => l_person_id,
      p_evaluation_function   => NULL,
      p_evaluation_date       => SYSDATE,
      p_accrual_balance_table => l_accrual_table
   );

   ------------------------------------------------------------------------
   -- Return results as REF CURSOR
   ------------------------------------------------------------------------

   OPEN p_recordset FOR
      SELECT t.ACCURAL_PLAN_NAME   leave_type,
             t.ACCRUAL_NET_ENTITLEMENT leave_balance
      FROM TABLE(l_accrual_table) t;

EXCEPTION
   WHEN OTHERS THEN
      x_return_status := 'E';
      x_msg_data := 'Error in GetLeaveBalance: ' || SQLERRM;
      RETURN;

END GetLeaveBalance;



/*
  PROCEDURE GetLeaveBalance (
                              p_emp_num        IN VARCHAR2,
                              p_email          IN VARCHAR2,
                              p_username       IN VARCHAR2,
                              x_return_status  OUT VARCHAR2,
                              x_msg_data       OUT VARCHAR2,
                              p_recordset      OUT SYS_REFCURSOR
                            ) AS
  
     ------------------------------------------------------------------------
     -- Local Variables Declarations
     ------------------------------------------------------------------------
  
     l_person_id     NUMBER;
     l_exists_count  NUMBER;
  
  BEGIN
  
     ------------------------------------------------------------------------
     -- Values Assignments of Output Variables
     ------------------------------------------------------------------------
  
     x_return_status := 'S';
     x_msg_data      := NULL;
  
     DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
     DBMS_OUTPUT.PUT_LINE('--- Employee Leave Balance Details ---');
     DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
  
  
     ------------------------------------------------------------------------
     -- Validation of Input Parameters
     ------------------------------------------------------------------------
  
     IF (p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL) THEN
  
        x_return_status := 'E';
  
        x_msg_data := 'Please Provide Employee Number or Email Address or Username';
  
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
        RETURN;
  
     END IF;
  
  
     ------------------------------------------------------------------------
     -- Get PERSON_ID of Employee
     ------------------------------------------------------------------------
  
     BEGIN
  
        SELECT DISTINCT papf.person_id
        INTO l_person_id
        FROM per_all_people_f papf,
             fnd_user fu
        WHERE papf.person_id = fu.employee_id(+)
        AND SYSDATE BETWEEN papf.effective_start_date
                        AND papf.effective_end_date
        AND (
               papf.employee_number = p_emp_num
            OR UPPER(papf.email_address) = UPPER(p_email)
            OR fu.user_name = p_username
            );
  
     EXCEPTION
  
        WHEN NO_DATA_FOUND THEN
  
           x_return_status := 'E';
  
           x_msg_data := 'Employee not found';
  
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
           RETURN;
  
        WHEN TOO_MANY_ROWS THEN
  
           x_return_status := 'E';
  
           x_msg_data := 'Multiple Employees found';
  
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
           RETURN;
  
        WHEN OTHERS THEN
  
           x_return_status := 'E';
  
           x_msg_data := 'Error validating Employee: ' || SQLERRM;
  
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
           RETURN;
  
     END;
  
  
     ------------------------------------------------------------------------
     -- Validate Leave Balance Exists
     ------------------------------------------------------------------------
  
     BEGIN
  
        SELECT COUNT(1)
        INTO l_exists_count
        FROM per_all_people_f papf
        WHERE papf.person_id = l_person_id
        AND SYSDATE BETWEEN papf.effective_start_date
                        AND papf.effective_end_date;
  
        IF l_exists_count = 0 THEN
  
           x_return_status := 'E';
  
           x_msg_data := 'Leave Balance not found for the Employee';
  
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
           RETURN;
  
        END IF;
  
     EXCEPTION
  
        WHEN OTHERS THEN
  
           x_return_status := 'E';
  
           x_msg_data := 'Error validating Leave Balance: ' || SQLERRM;
  
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
           RETURN;
  
     END;
  
  
     ------------------------------------------------------------------------
     -- Fetch Employee Leave Balance Details
     ------------------------------------------------------------------------
  
     OPEN p_recordset FOR
  
        SELECT DISTINCT *
  
        FROM (
  
           SELECT
  
              papf.person_id           employee_id,
  
              papf.employee_number     employee_number,
  
              papf.full_name           employee_name,
  
              NVL(
                 TO_NUMBER(fab.accrual DEFAULT 0 ON CONVERSION ERROR),
                 0
              ) available_balance,
  
              NVL(abs.already_taken, 0) already_taken
  
           FROM per_all_people_f papf,
  
                nmt.ft_accrual_balance fab,
  
                (
                  SELECT
                     paa.person_id,
  
                     SUM(
                        NVL(
                           TRUNC(paa.date_projected_end)
                           - TRUNC(paa.date_projected_start),
                           0
                        )
                     ) already_taken
  
                  FROM per_absence_attendances paa
  
                  WHERE paa.date_projected_start BETWEEN
                        TRUNC(ADD_MONTHS(SYSDATE, -3), 'YEAR') + INTERVAL '3' MONTH
                    AND TRUNC(ADD_MONTHS(SYSDATE, 9), 'YEAR') + INTERVAL '2' MONTH + INTERVAL '30' DAY
  
                  GROUP BY paa.person_id
  
                ) abs
  
           WHERE papf.person_id = l_person_id
  
           AND papf.employee_number = fab.employee_number(+)
  
           AND papf.person_id = abs.person_id(+)
  
           AND SYSDATE BETWEEN papf.effective_start_date
                           AND papf.effective_end_date
  
        )
  
        WHERE available_balance > 0
  
        ORDER BY employee_number;
  
  
     DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"Leave Balance Retrieved Successfully"}');
  
  
  EXCEPTION
  
     ------------------------------------------------------------------------
     -- WHEN OTHERS
     ------------------------------------------------------------------------
  
     WHEN OTHERS THEN
  
        x_return_status := 'E';
  
        x_msg_data := 'Error in GetLeaveBalance: ' || SQLERRM;
  
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
        RETURN;
  
  END GetLeaveBalance;
  
*/  

  

PROCEDURE GetLeaveApprovers (
                                p_emp_num       IN VARCHAR2,
                                p_email         IN VARCHAR2,
                                p_username      IN VARCHAR2,
                                x_return_status OUT VARCHAR2,
                                x_msg_data      OUT VARCHAR2,
                                p_recordset     OUT SYS_REFCURSOR
                              ) AS

    ------------------------------------------------------------------------
    -- Local Variables
    ------------------------------------------------------------------------
    l_person_id NUMBER;

  BEGIN

    ------------------------------------------------------------------------
    -- Initialize Outputs
    ------------------------------------------------------------------------
    x_return_status := 'S';
    x_msg_data      := NULL;

    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
    DBMS_OUTPUT.PUT_LINE('--- Leave Approvers Details (Before Applying Leave) ---');
    DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');

    ------------------------------------------------------------------------
    -- Validation
    ------------------------------------------------------------------------
    IF (p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL) THEN

      x_return_status := 'E';
      x_msg_data := 'Please Provide Employee Number or Email Address or Username';

      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
      RETURN;

    END IF;

    ------------------------------------------------------------------------
    -- Get PERSON_ID
    ------------------------------------------------------------------------
    BEGIN

      SELECT DISTINCT papf.person_id
      INTO l_person_id
      FROM per_all_people_f papf,
           fnd_user fu
      WHERE papf.person_id = fu.employee_id(+)
      AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date
                             AND papf.effective_end_date
      AND (
             papf.employee_number = p_emp_num
          OR UPPER(papf.email_address) = UPPER(p_email)
          OR fu.user_name = p_username
          );

    EXCEPTION

      WHEN NO_DATA_FOUND THEN
        x_return_status := 'E';
        x_msg_data := 'Employee not found';
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
        RETURN;

      WHEN TOO_MANY_ROWS THEN
        x_return_status := 'E';
        x_msg_data := 'Multiple Employees found';
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
        RETURN;

      WHEN OTHERS THEN
        x_return_status := 'E';
        x_msg_data := 'Error validating Employee: ' || SQLERRM;
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
        RETURN;

    END;

   ------------------------------------------------------------------------
-- Fetch Approvers (Supervisor Hierarchy) with Approver Designation
------------------------------------------------------------------------
OPEN p_recordset FOR
  SELECT DISTINCT
    papf.employee_number        AS empid,
    papf.full_name              AS empname,
    hou.name                    AS department_name, 
    sup.employee_number         AS approver_empid,
    sup.full_name               AS approver_name,
    sup_pj.name                 AS approver_designation
  FROM per_all_people_f papf

  -- Employee Assignment
  JOIN per_assignments_f paaf
    ON paaf.person_id = papf.person_id
   AND paaf.primary_flag = 'Y'
   AND TRUNC(SYSDATE) BETWEEN paaf.effective_start_date 
                         AND paaf.effective_end_date

  -- Ensure Employee is Active (Important for production)
  AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date 
                        AND papf.effective_end_date

  -- Department (Organization)
  LEFT JOIN hr_all_organization_units hou
    ON paaf.organization_id = hou.organization_id

  -- Supervisor Person Details
  LEFT JOIN per_all_people_f sup
    ON sup.person_id = paaf.supervisor_id
   AND TRUNC(SYSDATE) BETWEEN sup.effective_start_date 
                         AND sup.effective_end_date

  -- Supervisor Assignment (for Job)
  LEFT JOIN per_assignments_f sup_asg
    ON sup_asg.person_id = sup.person_id
   AND sup_asg.primary_flag = 'Y'
   AND TRUNC(SYSDATE) BETWEEN sup_asg.effective_start_date 
                         AND sup_asg.effective_end_date

  -- Approver Job (Designation)
  LEFT JOIN per_jobs sup_pj
    ON sup_asg.job_id = sup_pj.job_id

  WHERE papf.person_id = l_person_id;

--        AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date
--                               AND papf.effective_end_date;

    ------------------------------------------------------------------------
    -- Success Message
    ------------------------------------------------------------------------
    DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"Leave Approvers Retrieved Successfully"}');

  EXCEPTION

    ------------------------------------------------------------------------
    -- WHEN OTHERS
    ------------------------------------------------------------------------
    WHEN OTHERS THEN

      x_return_status := 'E';
      x_msg_data := 'Error in GetLeaveApprovers: ' || SQLERRM;

      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
      RETURN;

  END GetLeaveApprovers;

/* =========================================================================
   PROCEDURE Name : ValidateLeave
   Description    : Validates Leave before submission using Oracle HR Transaction APIs.
   ========================================================================= */

PROCEDURE ValidateLeave (
                        p_emp_num           IN VARCHAR2,
                        p_email             IN VARCHAR2,
                        p_username          IN VARCHAR2,
                        p_business_group_id IN NUMBER,
                        p_absence_type_id   IN NUMBER,
                        p_start_date        IN DATE,
                        p_end_date          IN DATE,
                        p_comments          IN VARCHAR2,
                        p_document_id       IN   NUMBER,
                        x_return_status     OUT VARCHAR2,
                        x_msg_data          OUT VARCHAR2,
                        p_recordset      OUT SYS_REFCURSOR
                     ) AS

   ------------------------------------------------------------------------
   -- Local Variables
   ------------------------------------------------------------------------
   l_person_id            NUMBER;
   l_ovn                  NUMBER;
   l_full_name            VARCHAR2(240);
   
   -- Dates and Calcs
   l_trunc_start          DATE;
   l_trunc_end            DATE;
   l_absence_days         NUMBER;

   l_collision_count      NUMBER;
   
   -- Out variables for standard API
   l_absence_attendance_id NUMBER;
   l_occurrence           NUMBER;
   
   -- Warning OUT parameters required by the API
   l_absence_hours              NUMBER;
   l_dur_dys_less_warning       BOOLEAN;
   l_dur_hrs_less_warning       BOOLEAN;
   l_exceeds_pto_entit_warning  BOOLEAN;
   l_exceeds_run_total_warning  BOOLEAN;
   l_abs_overlap_warning        BOOLEAN;
   l_abs_day_after_warning      BOOLEAN;
   l_dur_overwritten_warning    BOOLEAN;
BEGIN

   ------------------------------------------------------------------------
   -- Default SUCCESS
   ------------------------------------------------------------------------
   x_return_status := 'S';
   x_msg_data      := NULL;

   ------------------------------------------------------------------------
   -- 1. Validation & Fetch Employee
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
         x_return_status := 'E';
         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
         RETURN;
      WHEN OTHERS THEN
         x_msg_data := 'Employee fetch issue: ' || SQLERRM;
         x_return_status := 'E';
         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
         RETURN;
   END;

   ------------------------------------------------------------------------
   -- NEW: Check for Overlapping Leave
   ------------------------------------------------------------------------
   IF l_person_id IS NOT NULL THEN
      SELECT COUNT(1) 
      INTO l_collision_count
      FROM per_absence_attendances
      WHERE person_id = l_person_id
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
      x_return_status := 'E'; 
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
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
   -- 3. Call Standard API with Validate => TRUE
   ------------------------------------------------------------------------
   BEGIN
       hr_person_absence_api.create_person_absence
       (p_validate                      => true
       ,p_effective_date                => TRUNC(SYSDATE)
       ,p_person_id                     => l_person_id
       ,p_business_group_id             => p_business_group_id
       ,p_absence_attendance_type_id    => p_absence_type_id
       ,p_date_start                    => l_trunc_start
       ,p_time_start                    => '08:00'
       ,p_date_end                      => l_trunc_end
       ,p_time_end                      => '17:00'
       ,p_absence_days                  => l_absence_days
       ,p_absence_hours                 => l_absence_hours
       ,p_absence_attendance_id         => l_absence_attendance_id
       ,p_object_version_number         => l_ovn
       ,p_occurrence                    => l_occurrence
       ,p_dur_dys_less_warning          => l_dur_dys_less_warning
       ,p_dur_hrs_less_warning          => l_dur_hrs_less_warning
       ,p_exceeds_pto_entit_warning     => l_exceeds_pto_entit_warning
       ,p_exceeds_run_total_warning     => l_exceeds_run_total_warning
       ,p_abs_overlap_warning           => l_abs_overlap_warning
       ,p_abs_day_after_warning         => l_abs_day_after_warning
       ,p_dur_overwritten_warning       => l_dur_overwritten_warning
       );
       
       IF l_exceeds_pto_entit_warning THEN
           DECLARE
               l_net_entitlement NUMBER := 0;
           BEGIN
               BEGIN
                    SELECT NVL(TO_NUMBER(fab.accrual DEFAULT 0 ON CONVERSION ERROR), 0)
                    INTO l_net_entitlement
                    FROM nmt.ft_accrual_balance fab, per_all_people_f papf 
                    WHERE papf.person_id = l_person_id 
                    AND papf.employee_number = fab.employee_number 
                    AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date 
                    AND ROWNUM = 1;
               EXCEPTION
                   WHEN OTHERS THEN
                       l_net_entitlement := 0;
               END;
               
               x_msg_data := 'You have applied for more leave than available leave balance. Your available leave balance is ' || l_net_entitlement;
           EXCEPTION
               WHEN OTHERS THEN
                   x_msg_data := 'You have applied for more leave than available leave balance. Your available leave balance is 0';
           END;
           x_return_status := 'E';
           OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
           RETURN;
       END IF;

       IF l_dur_dys_less_warning THEN
           x_msg_data := 'Validation failed: The duration in days is less than the calculated duration.';
           x_return_status := 'E';
           OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
           RETURN;
       END IF;

       IF l_dur_hrs_less_warning THEN
           x_msg_data := 'Validation failed: The duration in hours is less than the calculated duration.';
           x_return_status := 'E';
           OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
           RETURN;
       END IF;

       IF l_exceeds_run_total_warning THEN
           x_msg_data := 'Validation failed: This absence exceeds the running total for this absence type.';
           x_return_status := 'E';
           OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
           RETURN;
       END IF;

       IF l_abs_overlap_warning THEN
           x_msg_data := 'Validation failed: Absence overlaps with an existing leave record for this period.';
           x_return_status := 'E';
           OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
           RETURN;
       END IF;

       IF l_abs_day_after_warning THEN
           x_msg_data := 'Validation failed: There is an absence recorded the day after this one.';
           x_return_status := 'E';
           OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
           RETURN;
       END IF;

       IF l_dur_overwritten_warning THEN
           x_msg_data := 'Validation failed: The absence duration has been overwritten.';
           x_return_status := 'E';
           OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
           RETURN;
       END IF;

       x_msg_data := 'Validation successful';
       x_return_status := 'S';
       OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
       DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"' || x_msg_data || '"');

   EXCEPTION
       WHEN OTHERS THEN
           x_return_status := 'E';
           IF SQLERRM LIKE '%V_MSG_PENDING_LEAVES%' THEN
               DECLARE
                   l_net_entitlement NUMBER := 0;
               BEGIN
                   SELECT NVL(TO_NUMBER(fab.accrual DEFAULT 0 ON CONVERSION ERROR), 0)
                   INTO l_net_entitlement
                   FROM nmt.ft_accrual_balance fab, per_all_people_f papf 
                   WHERE papf.person_id = l_person_id 
                   AND papf.employee_number = fab.employee_number 
                   AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date 
                   AND ROWNUM = 1;
                   
                   x_msg_data := 'You have applied for more leave than available leave balance. Your available leave balance is ' || l_net_entitlement;
               EXCEPTION
                   WHEN OTHERS THEN
                       x_msg_data := 'You have applied for more leave than available leave balance. Your available leave balance is 0';
               END;
           ELSE
               x_msg_data := 'Validation failed: ' || SQLERRM;
           END IF;
           OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
   END;

END ValidateLeave;




/* =========================================================================
   PROCEDURE Name : ApplyLeave
   Description    : Applies Leave by directly inserting the request, then
                    using Oracle HR Transaction APIs and Workflow to populate 
                    all standard tracking tables (hr_api_transactions, wf_items, 
                    etc.) with fail-safe notification logic.
   ========================================================================= */

PROCEDURE ApplyLeave (
                        p_emp_num           IN VARCHAR2,
                        p_email             IN VARCHAR2,
                        p_username          IN VARCHAR2,
                        p_business_group_id IN NUMBER,
                        p_absence_type_id   IN NUMBER,
                        p_start_date        IN DATE,
                        p_end_date          IN DATE,
                        p_comments          IN VARCHAR2,
                        p_document_id       IN   NUMBER,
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
   -- 1. Pre-validation via ValidateLeave
   ------------------------------------------------------------------------
   
   ValidateLeave(
      p_emp_num           => p_emp_num,
      p_email             => p_email,
      p_username          => p_username,
      p_business_group_id => p_business_group_id,
      p_absence_type_id   => p_absence_type_id,
      p_start_date        => p_start_date,
      p_end_date          => p_end_date,
      p_comments          => p_comments,
      p_document_id       => p_document_id,
      x_return_status     => l_val_status,
      x_msg_data          => l_val_msg,
      p_recordset         => l_val_recordset
   ); 

   IF l_val_status = 'E' THEN
      x_return_status := 'E';
      x_msg_data      := l_val_msg;
      p_recordset     := l_val_recordset;
      RETURN;
   END IF;
   
   -- Close the validation cursor if opened to prevent memory leak
   IF l_val_recordset%ISOPEN THEN
      CLOSE l_val_recordset;
   END IF;

--   DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
--   DBMS_OUTPUT.PUT_LINE('--- Apply Leave (Direct Insert + Transaction API + WF + Notification) ---');
--   DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');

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
   -- NEW: Check for Overlapping Leave (Must be after fetching l_person_id)
   ------------------------------------------------------------------------
   IF l_person_id IS NOT NULL THEN
      SELECT COUNT(1) 
      INTO l_collision_count
      FROM per_absence_attendances
      WHERE person_id = l_person_id
        -- Standard Overlap Logic: (NewStart <= OldEnd) AND (OldStart <= NewEnd)
        AND TRUNC(p_start_date) <= date_end
        AND date_start           <= TRUNC(p_end_date);

      IF l_collision_count > 0 THEN
          x_return_status := 'E'; -- Changed to 'E' to stop processing
          x_msg_data := 'Error: Absence overlaps with an existing leave record for this period.';
          OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
          DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
          RETURN; -- Stop the procedure here to prevent duplicate insertion
      END IF;
   END IF;
  

   ------------------------------------------------------------------------
   -- 2. Prepare Dates & Calculate Working Days
   ------------------------------------------------------------------------
   l_trunc_start := p_start_date;
   l_trunc_end   := p_end_date;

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
   -- 5. Directly Create Leave Record (Fixes the missing record issue)
   ------------------------------------------------------------------------
   SELECT NVL(MAX(occurrence),0)+1
   INTO l_occurrence
   FROM per_absence_attendances
   WHERE person_id = l_person_id
   AND absence_attendance_type_id = p_absence_type_id;

   SELECT per_absence_attendances_s.NEXTVAL
   INTO l_new_id
   FROM dual;

   INSERT INTO per_absence_attendances
   (
      absence_attendance_id, business_group_id, absence_attendance_type_id,
      person_id, date_start, date_end, date_notification, absence_days,
      occurrence, authorising_person_id, object_version_number, comments,
      created_by, creation_date, last_updated_by, last_update_date, last_update_login
   )
   VALUES
   (
      l_new_id, p_business_group_id, p_absence_type_id,
      l_person_id, l_trunc_start, l_trunc_end, TRUNC(SYSDATE), l_absence_days,
      l_occurrence, l_approver_person_id, NVL(l_ovn, 1), p_comments,
      fnd_global.user_id, SYSDATE, fnd_global.user_id, SYSDATE, fnd_global.login_id
   );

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
   
   -- Explicitly link the Transaction to the Leave Record we just inserted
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
   -- 7. Create Transaction Step & Set Values (Populates steps & values)
   ------------------------------------------------------------------------
   hr_transaction_api.create_transaction_step(
        p_creator_person_id      => l_person_id,
        p_transaction_id         => l_transaction_id,
        p_api_name               => 'HR_ABSENCE_ATTENDANCE_API.CREATE_ABSENCE_ATTENDANCE',
        p_item_type              => l_wf_item_type,
        p_item_key               => l_wf_item_key,
        p_transaction_step_id    => l_transaction_step_id,
        p_object_version_number  => l_ovn
   );

   -- Setting the transaction values to mirror the leave entry fields
   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_PERSON_ID', l_person_id);
   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_BUSINESS_GROUP_ID', p_business_group_id);
   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_ABSENCE_ATTENDANCE_TYPE_ID', p_absence_type_id);
   hr_transaction_api.set_date_value(FALSE, l_transaction_step_id, l_person_id, 'P_DATE_START', l_trunc_start);
   hr_transaction_api.set_date_value(FALSE, l_transaction_step_id, l_person_id, 'P_DATE_END', l_trunc_end);
   hr_transaction_api.set_number_value(FALSE, l_transaction_step_id, l_person_id, 'P_ABSENCE_DAYS', l_absence_days);
   hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_COMMENTS', p_comments);
   hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_DOCUMENT_ID', p_document_id);
   hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_WORKFLOW_TYPE', 'Apply Leave');
   
   -- Adding Leave Request ID to the transaction step values
   hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_LEAVE_REQUEST_ID', TO_CHAR(l_new_id));
   -- Fetching New Leave Type Attribute
   BEGIN
      SELECT name 
      INTO l_leave_type 
      FROM per_absence_attendance_types 
      WHERE absence_attendance_type_id = p_absence_type_id;
      
      hr_transaction_api.set_varchar2_value(FALSE, l_transaction_step_id, l_person_id, 'P_LEAVE_TYPE', l_leave_type);
   EXCEPTION WHEN OTHERS THEN NULL; END;

   -- Fetching Requester Demographic Attributes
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
   -- 8. Start Workflow (Populates wf_items & activities)
   ------------------------------------------------------------------------
--   BEGIN
--      wf_engine.createprocess(l_wf_item_type, l_wf_item_key, l_wf_process);
--      
--      -- Link WF to the transaction ID we just created
--      wf_engine.setitemattrnumber(l_wf_item_type, l_wf_item_key, 'TRANSACTION_ID', l_transaction_id); 
--      wf_engine.setitemattrnumber(l_wf_item_type, l_wf_item_key, 'PERSON_ID', l_person_id);
--      
--      wf_engine.startprocess(l_wf_item_type, l_wf_item_key);
--   EXCEPTION
--      WHEN OTHERS THEN
--         DBMS_OUTPUT.PUT_LINE('WF Process Creation failed: ' || SQLERRM);
--   END;


------------------------------------------------------------------------
   -- 8. Start Workflow (Populates wf_items & activities)
   ------------------------------------------------------------------------
   BEGIN
      wf_engine.createprocess(l_wf_item_type, l_wf_item_key, l_wf_process);
      
      -- Safely attempt to set TRANSACTION_ID
      BEGIN
         wf_engine.setitemattrnumber(l_wf_item_type, l_wf_item_key, 'TRANSACTION_ID', l_transaction_id); 
      EXCEPTION
         WHEN OTHERS THEN
            NULL; -- Ignore if attribute doesn't exist
      END;

      -- Safely attempt to set PERSON_ID (Fixes the ORA-20002 Error)
      BEGIN
         wf_engine.setitemattrnumber(l_wf_item_type, l_wf_item_key, 'PERSON_ID', l_person_id);
      EXCEPTION
         WHEN OTHERS THEN
            NULL; -- Ignore if attribute doesn't exist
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
        /*          
        wf_notification.setattrtext
         (
            nid    => l_nid,
            aname  => 'SUBJECT',
            avalue => 'Leave Of Absence  V4.0 for '||l_req_first_name||' requires approval'
         );  */
         
         BEGIN
            wf_notification.setattrnumber(l_nid, 'TRANSACTION_ID', l_transaction_id);
         EXCEPTION
            WHEN OTHERS THEN
               NULL; -- Silent catch for missing attribute on the notification template
         END;
         
         -- ADD THIS BLOCK:
          BEGIN
             -- Set the 'WF_NOTE' attribute which is standard for storing comments in notifications
             wf_notification.setattrtext(l_nid, 'WF_NOTE', p_comments);
          EXCEPTION
             WHEN OTHERS THEN NULL; 
          END;

      END IF;
   EXCEPTION
      WHEN OTHERS THEN
         l_nid := NULL; -- Main notification send failed, ignore silently to avoid rollback
   END;


  update wf_notifications set item_key=l_wf_item_key where notification_id=l_nid;
  UPDATE wf_notifications
  SET item_key = l_wf_item_key,
      subject  = 'Leave Of Absence V4.0 for ' || l_req_first_name || ' requires approval'
  WHERE notification_id = l_nid;

   COMMIT;

   ------------------------------------------------------------------------
   -- 10. FINAL SUCCESS OUTPUT
   ------------------------------------------------------------------------
   Open p_recordset for
   select ABSENCE_ATTENDANCE_ID from per_absence_attendances where ABSENCE_ATTENDANCE_ID = l_new_id;
   
   DBMS_OUTPUT.PUT_LINE('==============================================');
   DBMS_OUTPUT.PUT_LINE('SUCCESS: Leave Request, Transaction, Workflow & Notification Created');
   DBMS_OUTPUT.PUT_LINE('Leave Request ID: ' || l_new_id);
   DBMS_OUTPUT.PUT_LINE('Transaction ID  : ' || l_transaction_id);
   DBMS_OUTPUT.PUT_LINE('Notification ID : ' || NVL(TO_CHAR(l_nid),'N/A'));
   DBMS_OUTPUT.PUT_LINE('Recipient Role  : ' || NVL(l_manager_role,'N/A'));
   DBMS_OUTPUT.PUT_LINE('Item Key        : ' || l_wf_item_key);
   DBMS_OUTPUT.PUT_LINE('==============================================');

   x_msg_data :=
      'Leave Request ID: ' || l_new_id ;

EXCEPTION
   ------------------------------------------------------------------------
   -- 11. FINAL SAFETY NET (NO ERROR OUT)
   ------------------------------------------------------------------------
   WHEN OTHERS THEN
      ROLLBACK;
      x_return_status := 'S';  -- IMPORTANT: STILL SUCCESS
      x_msg_data := 'Processed with warnings: ' || SQLERRM;
      DBMS_OUTPUT.PUT_LINE('==============================================');
      DBMS_OUTPUT.PUT_LINE('Processed with warnings');
      DBMS_OUTPUT.PUT_LINE('Message : ' || SQLERRM);
      DBMS_OUTPUT.PUT_LINE('==============================================');

END ApplyLeave;




  /* =========================================================================
   PROCEDURE Name : GetLeaveRequestApprovers
   Description    : Returns Leave Request Approvers Details including
                    approver information, leave status, and assigned date.

   Change History :
   =========================================================================
   Author                    Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed             1.0         22.Feb.2026    Initial Creation
   ========================================================================= */
  
 PROCEDURE GetLeaveRequestApprovers (
                                       p_emp_num           IN VARCHAR2,
                                       p_email             IN VARCHAR2,
                                       p_username          IN VARCHAR2,
                                       p_leave_request_id  IN NUMBER,
                                       x_return_status     OUT VARCHAR2,
                                       x_msg_data          OUT VARCHAR2,
                                       p_recordset         OUT SYS_REFCURSOR
                                     ) AS
  
     ------------------------------------------------------------------------
     -- Local Variables Declarations
     ------------------------------------------------------------------------
  
     l_person_id     NUMBER;
     l_exists_count  NUMBER;
  
 BEGIN
  
     ------------------------------------------------------------------------
     -- Values Assignments of Output Variables
     ------------------------------------------------------------------------
  
     x_return_status := 'S';
     x_msg_data      := NULL;
  
     DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
     DBMS_OUTPUT.PUT_LINE('--- Leave Request Approvers Details ---');
     DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
  
  
     ------------------------------------------------------------------------
     -- Validation of Mandatory Parameters
     ------------------------------------------------------------------------
  
     IF p_leave_request_id IS NULL THEN
  
        x_return_status := 'E';
  
        x_msg_data := 'Please Provide Leave Request ID';
  
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
        RETURN;
  
     END IF;
  
  
     IF (p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL) THEN
  
        x_return_status := 'E';
  
        x_msg_data := 'Please Provide Employee Number or Email Address or Username';
  
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
        RETURN;
  
     END IF;
  
  
     ------------------------------------------------------------------------
     -- Get PERSON_ID of Employee
     ------------------------------------------------------------------------
  
     BEGIN
  
        SELECT DISTINCT papf.person_id
        INTO l_person_id
        FROM per_all_people_f papf,
             fnd_user fu
        WHERE papf.person_id = fu.employee_id(+)
        AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date
                               AND papf.effective_end_date
        AND (
               papf.employee_number = p_emp_num
            OR UPPER(papf.email_address) = UPPER(p_email)
            OR fu.user_name = p_username
            );
  
     EXCEPTION
  
        WHEN NO_DATA_FOUND THEN
  
           x_return_status := 'E';
           x_msg_data := 'Employee not found';
  
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
           RETURN;
  
        WHEN TOO_MANY_ROWS THEN
  
           x_return_status := 'E';
           x_msg_data := 'Multiple Employees found';
  
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
           RETURN;
  
        WHEN OTHERS THEN
  
           x_return_status := 'E';
           x_msg_data := 'Error validating Employee: ' || SQLERRM;
  
           DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
           RETURN;
  
     END;
  
  
     ------------------------------------------------------------------------
     -- Validate Leave Request Exists (Modified to handle Cancelled/Deleted)
     ------------------------------------------------------------------------
     BEGIN
        -- 1. Check if it exists in the active Absence table
        SELECT COUNT(1)
        INTO l_exists_count
        FROM per_absence_attendances paa
        WHERE paa.absence_attendance_id = p_leave_request_id;

        -- 2. If not in Absences, check if it exists as a Canceled Transaction
        IF l_exists_count = 0 THEN
           SELECT COUNT(1)
           INTO l_exists_count
           FROM hr_api_transactions
           WHERE transaction_ref_id = p_leave_request_id
             AND status = 'CANCELED';
             
           -- 3. If still 0, then it truly does not exist
           IF l_exists_count = 0 THEN
              x_return_status := 'E';
              x_msg_data := 'Leave Request not found (or purged) for the Employee';
              DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
              RETURN;
           END IF;
        END IF;

     EXCEPTION
        WHEN OTHERS THEN
           x_return_status := 'E';
           x_msg_data := 'Error validating Leave Request: ' || SQLERRM;
           RETURN;
     END;
  
  
     ------------------------------------------------------------------------
     -- Fetch Leave Request Approvers Details
     ------------------------------------------------------------------------
  OPEN p_recordset FOR
    SELECT DISTINCT
           paa.absence_attendance_id      AS request_id,
           papf.employee_number           AS empid,
           papf.full_name                 AS empname,
           paa.date_start                 AS start_date,
           paa.date_end                   AS end_date,
           paat.name                      AS leavetype,
           
           -- NEW COLUMNS
           hat.creation_date              AS requested_datetime,
           hat.last_update_date           AS approved_datetime,
           
           -- NEW COLUMN: Requester Designation
           req_job.name                   AS requester_designation,
           
           -- Approver Details
           sup.employee_number            AS approver_emp_num,
           sup.full_name                  AS approver_name,
           sup_job.name                   AS approver_designation,
           
           -- Status logic: prioritizing the Transaction table status
           CASE 
             WHEN hat.status = 'W'   THEN 'PENDING'
             WHEN hat.status = 'AC'  THEN 'APPROVED'
             WHEN hat.status = 'REJ' THEN 'REJECTED'
             ELSE NVL(wn.status, 'APPROVED') 
           END                            AS status,
           
           -- The Comment from Workflow
           wfc.user_comment               AS user_comment
           
    FROM per_absence_attendances paa
    
    -- 1. Leave Type Join
    JOIN per_absence_attendance_types paat 
      ON paa.absence_attendance_type_id = paat.absence_attendance_type_id
      
    -- 2. Employee Details
    LEFT JOIN per_all_people_f papf 
      ON papf.person_id = paa.person_id
      AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date
     
    -- 3. Employee Assignment (To find the Supervisor/Approver ID)
    LEFT JOIN per_assignments_f paaf
      ON paaf.person_id = paa.person_id
      AND paaf.primary_flag = 'Y'
      AND TRUNC(SYSDATE) BETWEEN paaf.effective_start_date AND paaf.effective_end_date

    -- NEW JOIN: Requester Assignment for Designation
    LEFT JOIN per_assignments_f req_asg
      ON req_asg.person_id = papf.person_id
      AND req_asg.primary_flag = 'Y'
      AND TRUNC(SYSDATE) BETWEEN req_asg.effective_start_date AND req_asg.effective_end_date

    -- NEW JOIN: Requester Job (Designation)
    LEFT JOIN per_jobs req_job
      ON req_asg.job_id = req_job.job_id

    -- 4. Supervisor/Approver Personal Details
    LEFT JOIN per_all_people_f sup
      ON sup.person_id = paaf.supervisor_id
      AND TRUNC(SYSDATE) BETWEEN sup.effective_start_date AND sup.effective_end_date

    -- 5. Supervisor/Approver Designation (Job)
    LEFT JOIN per_assignments_f sup_asg
      ON sup_asg.person_id = sup.person_id
      AND sup_asg.primary_flag = 'Y'
      AND TRUNC(SYSDATE) BETWEEN sup_asg.effective_start_date AND sup_asg.effective_end_date
    LEFT JOIN per_jobs sup_job
      ON sup_asg.job_id = sup_job.job_id
     
    -- 6. HR API Transactions (The Bridge)
    LEFT JOIN hr_api_transactions hat 
      ON hat.transaction_ref_id = paa.absence_attendance_id
     AND hat.transaction_ref_table = 'PER_ABSENCE_ATTENDANCES'
     
    -- 7. Workflow Statuses
    LEFT JOIN wf_item_activity_statuses wias 
      ON wias.item_type = hat.item_type
     AND wias.item_key  = hat.item_key
     
    -- 8. Workflow Notifications
    LEFT JOIN wf_notifications wn 
      ON wn.notification_id = wias.notification_id
      
    -- 9. Workflow Comments
    LEFT JOIN wf_comments wfc 
      ON wfc.notification_id = wias.notification_id
       
    WHERE paa.person_id = l_person_id
      AND paa.absence_attendance_id = p_leave_request_id;

      
--    ORDER BY wfc.comment_date DESC; -- Show most recent comments first
  
  
     DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"Leave Request Approvers Retrieved Successfully"}');
  
  
  EXCEPTION
  
     ------------------------------------------------------------------------
     -- WHEN OTHERS
     ------------------------------------------------------------------------
  
     WHEN OTHERS THEN
  
        x_return_status := 'E';
  
        x_msg_data := 'Error in GetLeaveRequestApprovers: ' || SQLERRM;
  
        DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
  
        RETURN;
  
  END GetLeaveRequestApprovers;



/* =========================================================================
   PROCEDURE Name : GetLeaveRequestPendingActions
   Description    : Retrieves all leave requests with 'PENDING' status 
                    specifically awaiting action from the provided manager.
                    Manager identified by Emp Num, Email, or Username.

   Change History :
   =========================================================================
   Author                    Version      Dated          Details/Revision
   =========================================================================
   Prem Mohammed                 1.3          03.Apr.2026    Switched to WF Joins
   ========================================================================= */

PROCEDURE GetLeaveRequestPendingActions (
    p_emp_num        IN  VARCHAR2 DEFAULT NULL,
    p_email          IN  VARCHAR2 DEFAULT NULL, -- Optional
    p_username       IN  VARCHAR2 DEFAULT NULL, -- Optional
    x_return_status  OUT VARCHAR2,
    x_msg_data       OUT VARCHAR2,
    p_recordset      OUT SYS_REFCURSOR
) AS
    ------------------------------------------------------------------------
    -- Local Variables
    ------------------------------------------------------------------------
    l_proc_name         VARCHAR2(100) := 'GetLeaveRequestPendingActions';
    l_manager_user_name VARCHAR2(100);

BEGIN
    ------------------------------------------------------------------------
    -- 1. Initialization
    ------------------------------------------------------------------------
    x_return_status := 'S';
    x_msg_data      := NULL;

    ------------------------------------------------------------------------
    -- 2. Get Manager User Name (Used for Workflow/Notification context)
    ------------------------------------------------------------------------
    BEGIN
        SELECT fu.user_name
        INTO   l_manager_user_name
        FROM   fnd_user fu,
               per_all_people_f papf
        WHERE  fu.employee_id = papf.person_id
        AND    TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND    (papf.employee_number = p_emp_num 
                OR UPPER(fu.user_name) = UPPER(p_username)
                OR UPPER(papf.email_address) = UPPER(p_email))
        AND    ROWNUM = 1;
    EXCEPTION
        WHEN OTHERS THEN
            l_manager_user_name := NULL; -- Continue even if user record not found
    END;

    ------------------------------------------------------------------------
    -- 3. Fetch Pending Leave Requests using Query 1 Logic
    ------------------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT DISTINCT
               paa.absence_attendance_id      AS request_id,
               papf.employee_number           AS empid,
               papf.full_name                 AS empname,
               paa.date_start                 AS start_date,
               paa.date_end                   AS end_date,
               paat.name                      AS leavetype,
               
               -- Approver Details
               sup.employee_number            AS approver_emp_num,
               sup.full_name                  AS approver_name,
               sup_job.name                   AS approver_designation,
               
               -- Status logic exactly as per your working query
               CASE 
                 WHEN hat.status = 'W'   THEN 'PENDING'
                 WHEN hat.status = 'AC'  THEN 'APPROVED'
                 WHEN hat.status = 'REJ' THEN 'REJECTED'
                 ELSE NVL(wn.status, 'PENDING') 
               END                            AS status,
               
               -- The Comment from Workflow
               wfc.user_comment               AS user_comment
               
        FROM per_absence_attendances paa
        
        -- 1. Leave Type Join
        JOIN per_absence_attendance_types paat 
          ON paa.absence_attendance_type_id = paat.absence_attendance_type_id
          
        -- 2. Requester (Subordinate) Details
        LEFT JOIN per_all_people_f papf 
          ON papf.person_id = paa.person_id
          AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date
         
        -- 3. Employee Assignment (To find the Supervisor link)
        LEFT JOIN per_assignments_f paaf
          ON paaf.person_id = paa.person_id
          AND paaf.primary_flag = 'Y'
          AND TRUNC(SYSDATE) BETWEEN paaf.effective_start_date AND paaf.effective_end_date

        -- 4. Supervisor/Approver Personal Details (DRIVING FILTER)
        LEFT JOIN per_all_people_f sup
          ON sup.person_id = paaf.supervisor_id
          AND TRUNC(SYSDATE) BETWEEN sup.effective_start_date AND sup.effective_end_date

        -- 5. Supervisor Designation
        LEFT JOIN per_assignments_f sup_asg
          ON sup_asg.person_id = sup.person_id
          AND sup_asg.primary_flag = 'Y'
          AND TRUNC(SYSDATE) BETWEEN sup_asg.effective_start_date AND sup_asg.effective_end_date
        LEFT JOIN per_jobs sup_job
          ON sup_asg.job_id = sup_job.job_id
         
        -- 6. HR API Transactions (The Bridge)
        LEFT JOIN hr_api_transactions hat 
          ON hat.transaction_ref_id = paa.absence_attendance_id
          AND hat.transaction_ref_table = 'PER_ABSENCE_ATTENDANCES'
         
        -- 7. Workflow Statuses
        LEFT JOIN wf_item_activity_statuses wias 
          ON wias.item_type = hat.item_type
          AND wias.item_key  = hat.item_key
         
        -- 8. Workflow Notifications
        LEFT JOIN wf_notifications wn 
          ON wn.notification_id = wias.notification_id
          
        -- 9. Workflow Comments
        LEFT JOIN wf_comments wfc 
          ON wfc.notification_id = wias.notification_id
           
        WHERE 
            -- Filter driven by Manager Employee Number
            sup.employee_number = p_emp_num
            
            -- Ensure we only see current Pending items (Status 'Working')
            AND hat.status = 'W';
            
            -- Check if it is currently in the Manager's Inbox
--            AND (wn.recipient_role = l_manager_user_name OR l_manager_user_name IS NULL)
--            AND wn.status = 'OPEN';

EXCEPTION
    WHEN OTHERS THEN
        x_return_status := 'E';
        x_msg_data := 'Error in ' || l_proc_name || ': ' || SQLERRM;
        
        IF NOT p_recordset%ISOPEN THEN
            OPEN p_recordset FOR SELECT NULL FROM DUAL WHERE 1=0;
        END IF;
END GetLeaveRequestPendingActions;




/* =========================================================================
   PROCEDURE Name : ActionLeaveRequest
   Description    : Approves or Rejects a Leave Request. Handles workflow 
                    notification cleanup and base table data management 
                    (deletes the record if rejected).

   Change History :
   =========================================================================
   Author                    Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed             1.0         27.Mar.2026    Initial Creation
   ========================================================================= */
PROCEDURE ActionLeaveRequest (
                                p_emp_num           IN  VARCHAR2, -- Manager's Identifier
                                p_email             IN  VARCHAR2, -- Manager's Identifier
                                p_username          IN  VARCHAR2, -- Manager's Identifier
                                p_notification_id   IN  NUMBER,   -- Workflow Notification Id (drives resolution)
                                p_action            IN  VARCHAR2, -- 'APPROVE' or 'REJECT'
                                p_comments          IN  VARCHAR2, -- Manager's Comments
                                x_return_status     OUT NOCOPY VARCHAR2,
                                x_msg_data          OUT NOCOPY VARCHAR2,
                                p_recordset         OUT NOCOPY SYS_REFCURSOR
                             ) AS

   ------------------------------------------------------------------------
   -- Local Variable Declarations
   ------------------------------------------------------------------------
   l_actor_person_id   NUMBER;
   l_transaction_id    NUMBER;
   l_leave_request_id  NUMBER;        -- Resolved from the notification chain
   l_item_type         VARCHAR2(30);
   l_item_key          VARCHAR2(240);
   l_current_status    VARCHAR2(30);
   l_notif_status      VARCHAR2(30);
   l_leave_exists      NUMBER;
   l_notification_id   NUMBER;

   -- Notification cleanup cursor: closes every OPEN notification that
   -- carries this transaction's TRANSACTION_ID attribute.
   CURSOR c_open_notifications (p_txn_id NUMBER) IS
      SELECT wn.notification_id
      FROM   wf_notifications wn
      JOIN   wf_notification_attributes wna
        ON   wn.notification_id = wna.notification_id
      WHERE  wna.name = 'TRANSACTION_ID'
        AND  wna.number_value = p_txn_id
        AND  wn.status = 'OPEN';

BEGIN

   ------------------------------------------------------------------------
   -- Default SUCCESS Assignment
   ------------------------------------------------------------------------
   x_return_status := 'S';
   x_msg_data      := NULL;

   DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
   DBMS_OUTPUT.PUT_LINE('--- Action Leave Request: ' || UPPER(p_action) || ' ---');
   DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');

   ------------------------------------------------------------------------
   -- 1. Validation of Mandatory Parameters
   ------------------------------------------------------------------------
   IF p_notification_id IS NULL THEN
      x_return_status := 'E';
      x_msg_data := 'Please Provide Notification ID';
      OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
      RETURN;
   END IF;

   IF UPPER(p_action) NOT IN ('APPROVE', 'REJECT') THEN
      x_return_status := 'E';
      x_msg_data := 'Action must be exactly APPROVE or REJECT';
      OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
      RETURN;
   END IF;

   IF (p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL) THEN
      x_return_status := 'E';
      x_msg_data := 'Please Provide Manager/Actor identifier (Emp Num, Email, or Username)';
      OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
      RETURN;
   END IF;

   ------------------------------------------------------------------------
   -- 2. Identify the Actor (Manager processing the action)
   ------------------------------------------------------------------------
   BEGIN
      SELECT DISTINCT papf.person_id
      INTO   l_actor_person_id
      FROM   per_all_people_f papf, fnd_user fu
      WHERE  papf.person_id = fu.employee_id(+)
      AND    TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date
      AND    (
                papf.employee_number      = p_emp_num
             OR UPPER(papf.email_address) = UPPER(p_email)
             OR fu.user_name              = p_username
             );
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         x_return_status := 'E';
         x_msg_data := 'Actor/Manager not found based on provided inputs';
         OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
         RETURN;
      WHEN OTHERS THEN
         x_return_status := 'E';
         x_msg_data := 'Error validating Actor: ' || SQLERRM;
         OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
         RETURN;
   END;

   ------------------------------------------------------------------------
   -- 3. Resolve Leave Request context FROM the Notification
   --    Chain:  NOTIFICATION_ID
   --              -> ITEM_TYPE / ITEM_KEY   (WF_ITEM_ACTIVITY_STATUSES;
   --                 fallback = parse WF_NOTIFICATIONS.CONTEXT)
   --              -> HR_API_TRANSACTIONS    (matched on ITEM_TYPE/ITEM_KEY)
   --              -> TRANSACTION_REF_ID     (= Leave Request / Absence Id)
   ------------------------------------------------------------------------

   -- 3a. Confirm the notification exists.
   BEGIN
      SELECT wn.status
      INTO   l_notif_status
      FROM   wf_notifications wn
      WHERE  wn.notification_id = p_notification_id;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         x_return_status := 'E';
         x_msg_data := 'Notification ID ' || p_notification_id || ' not found';
         OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
         RETURN;
   END;

   -- 3b. Resolve ITEM_TYPE / ITEM_KEY.
   --     WF_NOTIFICATIONS has no ITEM_KEY column, so the live link is
   --     WF_ITEM_ACTIVITY_STATUSES. If that row has been purged we fall
   --     back to parsing CONTEXT ('ITEMTYPE:ITEMKEY:ACTID') on the notif.
   BEGIN
      SELECT wn.message_type,
                   wn.item_key
            INTO   l_item_type, l_item_key
            FROM   wf_notifications wn
            WHERE  wn.notification_id = p_notification_id
--            AND    wn.context IS NOT NULL
            AND    ROWNUM = 1;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         BEGIN
            SELECT wn.message_type,
                   wn.item_key
            INTO   l_item_type, l_item_key
            FROM   wf_notifications wn
            WHERE  wn.notification_id = p_notification_id;
--            AND    wn.context IS NOT NULL;
         EXCEPTION
            WHEN NO_DATA_FOUND THEN
               l_item_type := NULL;
               l_item_key  := NULL;
         END;
   END;

   IF l_item_key IS NULL THEN
      x_return_status := 'E';
      x_msg_data := 'Unable to resolve workflow item (ITEM_KEY) for Notification ' || p_notification_id;
      OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
      RETURN;
   END IF;

   -- 3c. Resolve the HR transaction and the underlying Leave Request Id.
   BEGIN
      SELECT hat.transaction_id,
             hat.transaction_ref_id,
             hat.status
      INTO   l_transaction_id,
             l_leave_request_id,
             l_current_status
      FROM   hr_api_transactions hat
      WHERE  hat.item_type = l_item_type
      AND    hat.item_key  = l_item_key
      AND    hat.transaction_ref_table = 'PER_ABSENCE_ATTENDANCES'
      AND    ROWNUM = 1;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         x_return_status := 'E';
         x_msg_data := 'No Leave (PER_ABSENCE_ATTENDANCES) transaction found for Notification ' || p_notification_id;
         OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
         RETURN;
   END;

   IF l_leave_request_id IS NULL THEN
      x_return_status := 'E';
      x_msg_data := 'Transaction resolved but TRANSACTION_REF_ID (Leave Request Id) is NULL for Notification ' || p_notification_id;
      OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
      RETURN;
   END IF;

   DBMS_OUTPUT.PUT_LINE('Notification Status   : ' || l_notif_status);
   DBMS_OUTPUT.PUT_LINE('Resolved Item Type    : ' || l_item_type);
   DBMS_OUTPUT.PUT_LINE('Resolved Item Key     : ' || l_item_key);
   DBMS_OUTPUT.PUT_LINE('Resolved Transaction  : ' || l_transaction_id);
   DBMS_OUTPUT.PUT_LINE('Resolved Leave Req Id : ' || l_leave_request_id);

   ------------------------------------------------------------------------
   -- 4. Validate the base Leave record & guard against re-processing
   ------------------------------------------------------------------------
   SELECT COUNT(1)
   INTO   l_leave_exists
   FROM   per_absence_attendances
   WHERE  absence_attendance_id = l_leave_request_id;

   IF l_leave_exists = 0 THEN
      x_return_status := 'E';
      x_msg_data := 'Leave Request not found. It may have already been rejected/deleted.';
      OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
      RETURN;
   END IF;

   IF l_current_status = 'AC' THEN
      x_return_status := 'E';
      x_msg_data := 'VALIDATION_ERROR: This leave request is already APPROVED and cannot be processed again.';
      OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
      RETURN;
   ELSIF l_current_status = 'REJ' THEN
      x_return_status := 'E';
      x_msg_data := 'VALIDATION_ERROR: This leave request was already REJECTED.';
      OPEN p_recordset FOR SELECT x_msg_data AS message FROM dual;
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"');
      RETURN;
   END IF;

   ------------------------------------------------------------------------
   -- 5. Close the open Workflow Notifications for this transaction
   ------------------------------------------------------------------------
   IF l_transaction_id IS NOT NULL THEN
      FOR rec IN c_open_notifications(l_transaction_id) LOOP
         BEGIN
            l_notification_id := rec.notification_id;

            UPDATE wf_notifications
               SET status   = 'CLOSED',
                   end_date = SYSDATE
             WHERE notification_id = rec.notification_id;

            wf_notification.cancel(
               nid            => rec.notification_id,
               cancel_comment => SUBSTR('Actioned via API (' || UPPER(p_action) || ')'
                                        || CASE WHEN p_comments IS NOT NULL
                                                THEN ' - ' || p_comments END, 1, 4000)
            );
            commit;
         EXCEPTION
            WHEN OTHERS THEN
               NULL; -- Silent catch to avoid breaking the DB transaction
         END;
      END LOOP;
   END IF;

   ------------------------------------------------------------------------
   -- 6. Perform the Core Database Action
   ------------------------------------------------------------------------
   IF UPPER(p_action) = 'APPROVE' THEN

      IF l_transaction_id IS NOT NULL THEN
         UPDATE hr_api_transactions
            SET status           = 'AC',
                last_update_date = SYSDATE,
                last_updated_by  = fnd_global.user_id
          WHERE transaction_id = l_transaction_id;
          
          UPDATE wf_notifications
               SET status   = 'CLOSED',
                   end_date = SYSDATE
             WHERE notification_id = p_notification_id;
      END IF;
      -- Base table record is kept untouched.

   ELSIF UPPER(p_action) = 'REJECT' THEN

      IF l_transaction_id IS NOT NULL THEN
         UPDATE hr_api_transactions
            SET status           = 'REJ',
                last_update_date = SYSDATE,
                last_updated_by  = fnd_global.user_id
          WHERE transaction_id = l_transaction_id;
      END IF;

      -- Delete the leave request from the base table since it was denied
      DELETE FROM per_absence_attendances
       WHERE absence_attendance_id = l_leave_request_id;

   END IF;

   COMMIT;

   ------------------------------------------------------------------------
   -- 7. FINAL SUCCESS OUTPUT
   ------------------------------------------------------------------------
   DBMS_OUTPUT.PUT_LINE('==============================================');
   DBMS_OUTPUT.PUT_LINE('SUCCESS: Leave Request Actioned Successfully');
   DBMS_OUTPUT.PUT_LINE('Action Applied  : ' || UPPER(p_action));
   DBMS_OUTPUT.PUT_LINE('Notification ID : ' || p_notification_id);
   DBMS_OUTPUT.PUT_LINE('Leave Request ID: ' || l_leave_request_id);
   DBMS_OUTPUT.PUT_LINE('Transaction ID  : ' || NVL(TO_CHAR(l_transaction_id), 'N/A'));
   DBMS_OUTPUT.PUT_LINE('Last Closed Ntf : ' || NVL(TO_CHAR(l_notification_id), 'N/A'));
   DBMS_OUTPUT.PUT_LINE('Actioned By PID : ' || l_actor_person_id);
   DBMS_OUTPUT.PUT_LINE('==============================================');

   x_msg_data := 'Leave Request ' || l_leave_request_id || ' successfully ' || p_action || 'D';
   OPEN p_recordset FOR
      SELECT x_msg_data         AS message,
             p_notification_id   AS notification_id,
             l_transaction_id    AS transaction_id,
             l_leave_request_id  AS leave_request_id
      FROM dual;
   DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"' || x_msg_data || '"}');

EXCEPTION
   ------------------------------------------------------------------------
   -- 8. FINAL SAFETY NET
   ------------------------------------------------------------------------
   WHEN OTHERS THEN
      ROLLBACK;
      x_return_status := 'E';
      x_msg_data := 'Critical Error in ActionLeaveRequest: ' || SQLERRM;
      DBMS_OUTPUT.PUT_LINE('==============================================');
      DBMS_OUTPUT.PUT_LINE('Processed with Errors');
      DBMS_OUTPUT.PUT_LINE('Message : ' || SQLERRM);
      DBMS_OUTPUT.PUT_LINE('==============================================');
      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"}');

END ActionLeaveRequest;


/* =========================================================================
   PROCEDURE Name : GetLeaveRequests
   Description    : Retrieves a list of leave requests and their statuses 
                    for a specific employee, optionally filtered by a date range.

   Change History :
   =========================================================================
   Author                    Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed             1.0         27.Mar.2026    Initial Creation
   ========================================================================= */

PROCEDURE GetLeaveRequests (
                              p_emp_num           IN VARCHAR2,
                              p_email             IN VARCHAR2,
                              p_username          IN VARCHAR2,
                              p_start_date        IN DATE,
                              p_end_date          IN DATE,
                              x_return_status     OUT VARCHAR2,
                              x_msg_data          OUT VARCHAR2,
                              p_recordset         OUT SYS_REFCURSOR
                           ) AS

   ------------------------------------------------------------------------
   -- Local Variables Declarations
   ------------------------------------------------------------------------

   l_person_id       NUMBER;

BEGIN

   ------------------------------------------------------------------------
   -- Values Assignments of Output Variables
   ------------------------------------------------------------------------

   x_return_status := 'S'; --[cite: 16, 70]
   x_msg_data      := NULL; --[cite: 17, 71]

   DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');
   DBMS_OUTPUT.PUT_LINE('--- Get Leave Requests ---');
   DBMS_OUTPUT.PUT_LINE('------------------------------------------------------------------------');


   ------------------------------------------------------------------------
   -- Validation of Mandatory Parameters
   ------------------------------------------------------------------------

   IF (p_emp_num IS NULL AND p_email IS NULL AND p_username IS NULL) THEN

      x_return_status := 'E'; --[cite: 72]
      x_msg_data := 'Please Provide Employee Number or Email Address or Username'; --[cite: 73]

      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"'); --[cite: 73]
      RETURN;

   END IF;


   ------------------------------------------------------------------------
   -- Get PERSON_ID of Employee
   ------------------------------------------------------------------------

   BEGIN

      SELECT DISTINCT papf.person_id
      INTO l_person_id
      FROM per_all_people_f papf,
           fnd_user fu
      WHERE papf.person_id = fu.employee_id(+) --[cite: 20, 77]
      AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date
                             AND papf.effective_end_date --[cite: 20, 77]
      AND (
             papf.employee_number = p_emp_num
          OR UPPER(papf.email_address) = UPPER(p_email)
          OR fu.user_name = p_username
          ); --[cite: 21, 78]

   EXCEPTION

      WHEN NO_DATA_FOUND THEN

         x_return_status := 'E'; --[cite: 79]
         x_msg_data := 'Employee not found'; --[cite: 80]

         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"'); --[cite: 80]
         RETURN;

      WHEN TOO_MANY_ROWS THEN

         x_return_status := 'E'; --[cite: 81]
         x_msg_data := 'Multiple Employees found'; --[cite: 81]

         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"'); --[cite: 82]
         RETURN;

      WHEN OTHERS THEN

         x_return_status := 'E'; --[cite: 82]
         x_msg_data := 'Error validating Employee: ' || SQLERRM; --[cite: 83]

         DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"'); --[cite: 83]
         RETURN;

   END;


   ------------------------------------------------------------------------
   -- Fetch Leave Requests into Cursor
   ------------------------------------------------------------------------
   
   -- We use NVL on dates so that if p_start_date or p_end_date are NULL, 
   -- the condition ignores the filter and fetches all records.
   
   OPEN p_recordset FOR
     SELECT distinct paa.absence_attendance_id      AS request_id,
         paa.date_start                 AS start_date,
         paa.date_end                   AS end_date,
         paat.name                      AS leavetype,
         
         -- Map SSHR Transaction Status
         CASE hat.status
            WHEN 'W'   THEN 'PENDING'
            WHEN 'AC'  THEN 'APPROVED'
            WHEN 'REJ' THEN 'REJECTED'
            ELSE 'APPROVED' 
         END                            AS status,
         
         -- Workflow Details for validation
--         hat.item_type,
--         hat.item_key,
--         wfc.action                     AS approver_action,
         wfc.user_comment               AS approver_comment
--         wfc.comment_date
         
  FROM per_absence_attendances paa
  
  -- Join for Leave Type
  JOIN per_absence_attendance_types paat 
    ON paa.absence_attendance_type_id = paat.absence_attendance_type_id
    
  -- Join Transaction table
  LEFT JOIN hr_api_transactions hat 
    ON hat.transaction_ref_id = paa.absence_attendance_id
   AND hat.transaction_ref_table = 'PER_ABSENCE_ATTENDANCES'
  
  -- RELAXED JOINS: 
  -- We join to statuses and comments directly to see every single entry
  LEFT JOIN wf_item_activity_statuses wias 
    ON wias.item_type = hat.item_type
   AND wias.item_key  = hat.item_key
  
  LEFT JOIN wf_comments wfc
    ON wfc.notification_id = wias.notification_id
  
  WHERE paa.person_id = l_person_id
       AND (p_start_date IS NULL OR paa.date_start >= TRUNC(p_start_date))
       AND (p_end_date IS NULL OR paa.date_end <= TRUNC(p_end_date))
       order by paa.date_start  desc;
    
--  ORDER BY paa.date_start DESC, wfc.comment_date DESC;



   DBMS_OUTPUT.PUT_LINE('"Status":"SUCCESS","Message":"Leave Requests Retrieved Successfully"}');


EXCEPTION

   ------------------------------------------------------------------------
   -- WHEN OTHERS
   ------------------------------------------------------------------------

   WHEN OTHERS THEN

      x_return_status := 'E'; --[cite: 105]
      x_msg_data := 'Error in GetLeaveRequests: ' || SQLERRM; --[cite: 105]

      DBMS_OUTPUT.PUT_LINE('"Status":"ERROR","Message":"' || x_msg_data || '"'); --[cite: 105]
      
      -- Ensure the cursor is safely handled on failure to avoid uninitialized variable errors
      OPEN p_recordset FOR SELECT NULL AS request_id FROM DUAL WHERE 1=2;

      RETURN;

END GetLeaveRequests;



/* =========================================================================
   PROCEDURE Name : CancelLeaveRequest
   Description    : Cancels leave safely (idempotent), prevents duplicate 
                    cancellations, aborts workflow, cleans transactions,
                    and removes absence record (soft delete behavior).
   ========================================================================= */
   
   
PROCEDURE CancelLeaveRequest (
    p_emp_num               IN VARCHAR2,
    p_email                 IN VARCHAR2,
    p_username              IN VARCHAR2,
    p_absence_attendance_id IN NUMBER,
    p_cancel_comments       IN VARCHAR2,
    x_return_status         OUT VARCHAR2,
    x_msg_data              OUT VARCHAR2,
    p_recordset             OUT SYS_REFCURSOR
) AS
    ------------------------------------------------------------------------
    -- Variables
    ------------------------------------------------------------------------
    l_transaction_id     NUMBER;
    l_item_type          VARCHAR2(30);
    l_item_key           VARCHAR2(240);
    l_person_id          NUMBER;
    l_employee_name      VARCHAR2(240);
    l_manager_role       VARCHAR2(100);
    l_exists_flag        NUMBER := 0;
    l_txn_status         VARCHAR2(30);
    l_nid                NUMBER;

    l_wf_item_type       VARCHAR2(8)  := 'HRSSA';
    l_cancel_msg_name    VARCHAR2(30) := 'HR_NOTIFY_APPROVER_V4_MSG3';

BEGIN
    x_return_status := 'S';
    x_msg_data      := NULL;

    ------------------------------------------------------------------------
    -- 1. Resolve Employee (Secure Identification)
    ------------------------------------------------------------------------
    BEGIN
        SELECT person_id, full_name
        INTO l_person_id, l_employee_name
        FROM (
            SELECT papf.person_id, papf.full_name
            FROM per_all_people_f papf,
                 fnd_user fu
            WHERE papf.person_id = fu.employee_id(+)
              AND TRUNC(SYSDATE) BETWEEN papf.effective_start_date 
                                      AND papf.effective_end_date
              AND (
                     papf.employee_number = p_emp_num OR
                     UPPER(papf.email_address) = UPPER(p_email) OR
                     fu.user_name = p_username
                  )
        )
        WHERE ROWNUM = 1;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_return_status := 'E';
            x_msg_data := 'Employee not found.';
            RETURN;
    END;

    ------------------------------------------------------------------------
    -- 2. Check if Leave Exists (Prevent Re-Cancel)
    ------------------------------------------------------------------------
    SELECT COUNT(1)
    INTO l_exists_flag
    FROM per_absence_attendances
    WHERE absence_attendance_id = p_absence_attendance_id
      AND person_id = l_person_id;

    IF l_exists_flag = 0 THEN
        x_return_status := 'E';
        x_msg_data := 'Leave already cancelled or does not exist.';
        
        OPEN p_recordset FOR
        SELECT 'ALREADY_CANCELLED' status,
               p_absence_attendance_id request_id
        FROM dual;

        RETURN;
    END IF;

    ------------------------------------------------------------------------
    -- 3. Fetch Transaction (Lock to Avoid Double Cancel)
    ------------------------------------------------------------------------
    BEGIN
        SELECT hat.transaction_id,
               hat.item_type,
               hat.item_key,
               hat.status
        INTO l_transaction_id,
             l_item_type,
             l_item_key,
             l_txn_status
        FROM hr_api_transactions hat
        WHERE hat.transaction_ref_table = 'PER_ABSENCE_ATTENDANCES'
          AND hat.transaction_ref_id    = p_absence_attendance_id
          AND hat.creator_person_id     = l_person_id
        FOR UPDATE NOWAIT;

        -- Prevent duplicate cancellation
        IF l_txn_status IN ('CANCELLED','ABORTED') THEN
            x_return_status := 'E';
            x_msg_data := 'Leave already cancelled (transaction marked).';

            OPEN p_recordset FOR
            SELECT 'ALREADY_CANCELLED' status,
                   p_absence_attendance_id request_id
            FROM dual;

            RETURN;
        END IF;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            l_transaction_id := NULL;
        WHEN OTHERS THEN
            x_return_status := 'E';
            x_msg_data := 'Unable to lock transaction (possibly in progress).';
            RETURN;
    END;

    ------------------------------------------------------------------------
    -- 4. Abort Workflow (Safe)
    ------------------------------------------------------------------------
    IF l_item_type IS NOT NULL AND l_item_key IS NOT NULL THEN
        BEGIN
            IF wf_item.item_exist(l_item_type, l_item_key) THEN
                wf_engine.abortprocess(l_item_type, l_item_key);
            END IF;
        EXCEPTION
            WHEN OTHERS THEN NULL;
        END;
    END IF;

    ------------------------------------------------------------------------
    -- 5. Cleanup Transactions (Strict Order)
    ------------------------------------------------------------------------
    IF l_transaction_id IS NOT NULL THEN

        DELETE FROM hr_api_transaction_values
        WHERE transaction_step_id IN (
            SELECT transaction_step_id
            FROM hr_api_transaction_steps
            WHERE transaction_id = l_transaction_id
        );

        DELETE FROM hr_api_transaction_steps
        WHERE transaction_id = l_transaction_id;

        UPDATE hr_api_transactions
        SET status = 'CANCELLED',
            last_update_date = SYSDATE,
            last_updated_by  = fnd_global.user_id
        WHERE transaction_id = l_transaction_id;

    END IF;

    ------------------------------------------------------------------------
    -- 6. Delete Absence Record (Soft Delete Behavior)
    ------------------------------------------------------------------------
    DELETE FROM per_absence_attendances
    WHERE absence_attendance_id = p_absence_attendance_id
      AND person_id = l_person_id;

    ------------------------------------------------------------------------
    -- 7. Notify Manager (Optional)
    ------------------------------------------------------------------------
    BEGIN
        SELECT wr.name
        INTO l_manager_role
        FROM per_all_assignments_f a,
             wf_roles wr
        WHERE a.person_id = l_person_id
          AND a.primary_flag = 'Y'
          AND TRUNC(SYSDATE) BETWEEN a.effective_start_date 
                                  AND a.effective_end_date
          AND a.supervisor_id = wr.orig_system_id
          AND wr.orig_system = 'PER'
          AND ROWNUM = 1;

        l_nid := wf_notification.send(
                    role     => l_manager_role,
                    msg_type => l_wf_item_type,
                    msg_name => l_cancel_msg_name
                 );

        wf_notification.setattrtext(
            l_nid,
            'WF_NOTE',
            'Leave Cancelled: ' || l_employee_name ||
            ' (Emp# ' || NVL(p_emp_num,'N/A') || ')' ||
            ', Request ID: ' || p_absence_attendance_id ||
            ', Reason: ' || p_cancel_comments
        );

    EXCEPTION
        WHEN OTHERS THEN NULL;
    END;

    COMMIT;

    ------------------------------------------------------------------------
    -- 8. Output
    ------------------------------------------------------------------------
    x_msg_data := 'Leave request ' || p_absence_attendance_id || ' cancelled successfully.';

    OPEN p_recordset FOR
    SELECT 'SUCCESS' status,
           p_absence_attendance_id request_id
    FROM dual;

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;

        x_return_status := 'E';
        x_msg_data := 'Cancellation failed: ' || SQLERRM;

        OPEN p_recordset FOR
        SELECT 'ERROR' status,
               p_absence_attendance_id request_id
        FROM dual WHERE 1=2;

END CancelLeaveRequest;





PROCEDURE DependentNotif (
    p_item_key           IN VARCHAR2,
    p_username           IN VARCHAR2,
    p_display_name       IN VARCHAR2,
    p_forward_to_role    IN VARCHAR2,
    p_transaction_id     IN NUMBER,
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
    -- Declared here so the standalone BEGIN block below can reference them
    l_notification_id       NUMBER;
    l_username              VARCHAR2(100);
    l_forward_to_role_local VARCHAR2(320);
BEGIN
    -- Initialise local aliases used in the activity-status block
    l_username           := p_username;
    l_forward_to_role_local := p_forward_to_role;

    --------------------------------------------------------
    -- Build context
    --------------------------------------------------------
    l_context_fwd  := 'HRSSA:' || p_item_key || ':' || l_act_id_fwd;
    l_context_appr := 'HRSSA:' || p_item_key || ':' || l_act_id_appr;

    --------------------------------------------------------
    -- 1. Submitter Notification
    --------------------------------------------------------
    l_nid := WF_NOTIFICATION.SEND(
                 role     => p_username,
                 msg_type => 'HRSSA',
                 msg_name => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
             );

    BEGIN
        WF_NOTIFICATION.SETATTRTEXT(l_nid, 'PROCESS_DISPLAY_NAME',
            'Personal Information - Dependents And Beneficiaries');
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

    l_notification_id    := l_nid;   -- keep for activity-status block below
    x_first_notif_id     := l_nid;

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

    END LOOP;   -- end approver loop

    --------------------------------------------------------
    -- Activity Status population
    --------------------------------------------------------
    BEGIN

        DELETE FROM wf_item_activity_statuses WHERE item_key = p_item_key;

        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 43533,  'ACTIVE',    NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 56);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176916, 'COMPLETE',  'EQ',               NULL,                    NULL,           SYSDATE, SYSDATE, 23);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176954, 'NOTIFIED',  NULL,               l_forward_to_role_local, l_group_nid,    SYSDATE, SYSDATE, 29);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176968, 'COMPLETE',  NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 27);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176971, 'COMPLETE',  NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 21);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176980, 'COMPLETE',  NULL,               l_username,              l_notification_id, SYSDATE, SYSDATE, 25);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180783, 'ACTIVE',    NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 20);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180787, 'COMPLETE',  'APPROVAL',         NULL,                    NULL,           SYSDATE, SYSDATE, 18);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180791, 'COMPLETE',  'N',                NULL,                    NULL,           SYSDATE, SYSDATE, 16);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180796, 'COMPLETE',  'Y',                NULL,                    NULL,           SYSDATE, SYSDATE, 14);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180798, 'COMPLETE',  'F',                NULL,                    NULL,           SYSDATE, SYSDATE, 12);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180800, 'COMPLETE',  NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 10);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183170, 'COMPLETE',  'RESUBMIT',         NULL,                    NULL,           SYSDATE, SYSDATE, 59);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183172, 'COMPLETE',  'HR_NEXT',          NULL,                    NULL,           SYSDATE, SYSDATE, 66);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183176, 'ACTIVE',    NULL,               NULL,                    NULL,           SYSDATE, SYSDATE,  9);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183177, 'COMPLETE',  'HR_ADD_CONTACTS',  NULL,                    NULL,           SYSDATE, SYSDATE, 63);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183180, 'ACTIVE',    NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 69);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183184, 'COMPLETE',  'SUCCESS',          NULL,                    NULL,           SYSDATE, SYSDATE, 61);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183188, 'COMPLETE',  NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 57);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183740, 'NOTIFIED',  NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 32);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183748, 'COMPLETE',  'Y',                NULL,                    NULL,           SYSDATE, SYSDATE,  2);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183756, 'COMPLETE',  'NEXT',             NULL,                    NULL,           SYSDATE, SYSDATE,  7);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183764, 'COMPLETE',  'NEXT',             NULL,                    NULL,           SYSDATE, SYSDATE,  4);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183768, 'COMPLETE',  'HR_NEXT',          NULL,                    NULL,           SYSDATE, SYSDATE, 74);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183776, 'COMPLETE',  'NEXT',             NULL,                    NULL,           SYSDATE, SYSDATE, 77);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183778, 'COMPLETE',  'HR_ADD_UPD_CONTACT', NULL,                  NULL,           SYSDATE, SYSDATE, 72);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183788, 'COMPLETE',  NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 70);

        COMMIT;

    END;

    COMMIT;

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END DependentNotif;



PROCEDURE MaritalStatusNotif (
    p_item_key           IN VARCHAR2,
    p_username           IN VARCHAR2,
    p_display_name       IN VARCHAR2,
    p_forward_to_role    IN VARCHAR2,
    p_transaction_id     IN NUMBER,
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
    -- Declared here so the standalone BEGIN block below can reference them
    l_notification_id       NUMBER;
    l_username              VARCHAR2(100);
    l_forward_to_role_local VARCHAR2(320);
BEGIN
    -- Initialise local aliases used in the activity-status block
    l_username           := p_username;
    l_forward_to_role_local := p_forward_to_role;

    --------------------------------------------------------
    -- Build context
    --------------------------------------------------------
    l_context_fwd  := 'HRSSA:' || p_item_key || ':' || l_act_id_fwd;
    l_context_appr := 'HRSSA:' || p_item_key || ':' || l_act_id_appr;

    --------------------------------------------------------
    -- 1. Submitter Notification
    --------------------------------------------------------
    l_nid := WF_NOTIFICATION.SEND(
                 role     => p_username,
                 msg_type => 'HRSSA',
                 msg_name => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
             );

    BEGIN
        WF_NOTIFICATION.SETATTRTEXT(l_nid, 'PROCESS_DISPLAY_NAME',
            'Personal Information - Dependents And Beneficiaries');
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

    l_notification_id    := l_nid;   -- keep for activity-status block below
    x_first_notif_id     := l_nid;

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

    END LOOP;   -- end approver loop

    --------------------------------------------------------
    -- Activity Status population
    --------------------------------------------------------
    BEGIN

        DELETE FROM wf_item_activity_statuses WHERE item_key = p_item_key;

        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183170, 'COMPLETE', 'RESUBMIT', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 111);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 43533, 'ACTIVE', NULL, NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), NULL, 108);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183177, 'COMPLETE', 'HR_PROCESS_BASIC_DETAILS', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 115);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183184, 'COMPLETE', 'SUCCESS', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 113);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183188, 'COMPLETE', NULL, NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 109);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183726, 'COMPLETE', 'HR_UPDATE_BASIC_DETAILS', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 121);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183698, 'COMPLETE', 'HR_NEXT', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 123);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183736, 'COMPLETE', NULL, NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 119);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183179, 'ACTIVE', NULL, NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), NULL, 118);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183718, 'COMPLETE', 'HR_NEXT', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 126);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183722, 'COMPLETE', 'NEXT', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 131);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183714, 'COMPLETE', 'N', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 129);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183176, 'ACTIVE', NULL, NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), NULL, 141);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183706, 'COMPLETE', 'NEXT', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 136);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183704, 'COMPLETE', 'NEXT', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 139);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183700, 'COMPLETE', 'Y', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 134);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180796, 'COMPLETE', 'Y', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 146);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180798, 'COMPLETE', 'F', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 144);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180800, 'COMPLETE', NULL, NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 142);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180791, 'COMPLETE', 'N', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 148);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180787, 'COMPLETE', 'APPROVAL', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 150);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180783, 'ACTIVE', NULL, NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), NULL, 152);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176916, 'COMPLETE', 'EQ', NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 155);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176971, 'COMPLETE', NULL, NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 153);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176980, 'COMPLETE', NULL, l_username, l_notification_id, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 157);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176968, 'COMPLETE', NULL, NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), TO_DATE(sysdate,'DD-MON-RR'), 159);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183692, 'NOTIFIED', NULL, NULL, NULL, TO_DATE(sysdate,'DD-MON-RR'), NULL, 164);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176954, 'NOTIFIED', NULL, l_forward_to_role_local, l_group_nid, TO_DATE(sysdate,'DD-MON-RR'), NULL, 161);


        COMMIT;

    END;

    COMMIT;

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END MaritalStatusNotif;






/* =========================================================================
   PROCEDURE Name : UpdateMaritalStatus
   Description    : Update Marital Status and trigger Workflow Notification

   Change History :
   =========================================================================
   Author                Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed         1.0         24.Feb.2026    Initial Creation
   Prem Mohammed         1.1         03.Apr.2026    Added p_recordset output
   ========================================================================= */


PROCEDURE UpdateMaritalStatus (
    p_emp_num            IN VARCHAR2,
    p_email              IN VARCHAR2,
    p_username           IN VARCHAR2,
    p_new_marital_status IN VARCHAR2,
    p_document_id        IN NUMBER,
    p_effective_date     IN DATE,
    x_return_status      OUT VARCHAR2,
    x_msg_data           OUT VARCHAR2,
    p_recordset          OUT SYS_REFCURSOR
)
IS
    ----------------------------------------------------------------
    -- Core Variables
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

    l_activity_id       NUMBER := 183768;
    l_notification_id   NUMBER;

    ----------------------------------------------------------------
    -- Reusable insert_value (same as AddDependent)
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
    -- WF Attribute setters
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
    -- 1. Resolve Employee
    ------------------------------------------------------------
    SELECT papf.person_id,
           papf.business_group_id,
           paaf.assignment_id
    INTO   l_person_id,
           l_business_group_id,
           l_assignment_id
    FROM   per_all_people_f papf,
           per_all_assignments_f paaf
    WHERE  papf.person_id = paaf.person_id
    AND    papf.employee_number = p_emp_num
    AND    paaf.primary_flag = 'Y'
    AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
    AND    SYSDATE BETWEEN paaf.effective_start_date AND paaf.effective_end_date;

    ------------------------------------------------------------
    -- 2. User Context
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
    -- 3. Keys
    ------------------------------------------------------------
    SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL
    INTO   l_item_key FROM dual;

    SELECT hr_api_transactions_s.NEXTVAL
    INTO   l_transaction_id FROM dual;

    ------------------------------------------------------------
    -- 4. Transaction Header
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
    -- 5. Transaction Step (UPDATE PERSON)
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
    ------------------------------------------------------------
    insert_value('P_PERSON_ID', 'NUMBER', NULL, l_person_id, NULL);
    insert_value('P_ASSIGNMENT_ID', 'NUMBER', NULL, l_assignment_id, NULL);
    insert_value('P_MARITAL_STATUS', 'VARCHAR2', p_new_marital_status, NULL, NULL);
    insert_value('P_DOCUMENT_ID', 'VARCHAR2', p_document_id, NULL, NULL);
    insert_value('P_EFFECTIVE_DATE', 'DATE', NULL, NULL, p_effective_date);
    insert_value('P_ITEM_KEY', 'VARCHAR2', l_item_key, NULL, NULL);
    insert_value('P_ITEM_TYPE', 'VARCHAR2', 'HRSSA', NULL, NULL);
    insert_value('P_EMPLOYEE_NUMBER', 'NUMBER', p_emp_num, p_emp_num, NULL);
    insert_value('P_WORKFLOW_TYPE', 'VARCHAR2', 'Marital Status', NULL, NULL);

    ------------------------------------------------------------
    -- 7. Create Workflow
    ------------------------------------------------------------
    WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');

    ------------------------------------------------------------
    -- 8. Critical Attributes (aligned with AddDependent)
    ------------------------------------------------------------
    set_attr('PROCESS_NAME', 'HR_PERSONAL_INFO_JSP_PRC');
    set_attr('HR_PERINFO_PROCESS_SECTION', 'PERSONAL');
    set_attr('HR_PERINFO_ACTION_TYPE', 'UPDATE');

    set_attr_num('TRANSACTION_ID', l_transaction_id);
    set_attr_num('CURRENT_PERSON_ID', l_person_id);
    set_attr_num('CURRENT_ASSIGNMENT_ID', l_assignment_id);

    -- AME / Approval
    set_attr('HR_AME_TRAN_TYPE_ATTR', 'SSHRMS');
    set_attr('HR_RUNTIME_APPROVAL_REQ_FLAG', 'YES_DYNAMIC');
    set_attr('HR_APR_CATEGORY_ATTR', 'A');

    -- Submission
    set_attr('TRAN_SUBMIT', 'Y');

    ------------------------------------------------------------
    -- 9. Start Workflow
    ------------------------------------------------------------
    WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);

    ------------------------------------------------------------
    -- 10. Notification (Reuse your standard procedure)
    ------------------------------------------------------------
    MaritalStatusNotif(
        p_item_key        => l_item_key,
        p_username        => l_username,
        p_display_name    => l_username,
        p_forward_to_role => 'PQH_ROLE:19013',
        p_transaction_id  => l_transaction_id,
        x_first_notif_id  => l_notification_id
    );

    COMMIT;

    ------------------------------------------------------------
    -- 11. Output
    ------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT l_transaction_id AS transaction_id,
               l_item_key       AS item_key,
               l_notification_id AS notification_id,
               p_effective_date  AS effective_date,
               'SUCCESS' AS status,
               'Marital status updated via workflow' AS message
        FROM dual;

    x_return_status := 'S';

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        x_return_status := 'E';
        x_msg_data := SQLERRM;

        OPEN p_recordset FOR
            SELECT NULL, NULL, NULL, NULL, 'ERROR', x_msg_data FROM dual;
            
END UpdateMaritalStatus;


/* =========================================================================
   PROCEDURE Name : ActionMaritalStatus
   Description    : Approve or Reject a pending Marital Status change request.
                    Includes employee identification for security validation.

   Change History :
   =========================================================================
   Author                Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed         1.2         03.Apr.2026    Added ID params & Fix 904
   ========================================================================= */



PROCEDURE ActionMaritalStatus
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
   l_req_notification_id NUMBER;
   l_effective_date     DATE;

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


--
---------
--begin
--SELECT assigned_user
--INTO   l_assigned_user
--FROM   wf_item_activity_statuses
--WHERE  item_key        = l_item_key
--AND    process_activity = 176954;
--end;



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

DBMS_OUTPUT.PUT_LINE('notifiaction id : ' || p_notification_id);
DBMS_OUTPUT.PUT_LINE('recipient role: ' || l_recipient_role);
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
-- Marital Status Update (FROM STAGING, USING EMPLOYEE NUMBER)
-- ============================================================
IF UPPER(p_action) = 'APPROVE' THEN
   DECLARE
      l_item_key         VARCHAR2(100);
      l_emp_number       VARCHAR2(100);
      l_marital_status   VARCHAR2(10);
   BEGIN
      -- 1. Get item_key (transaction_id)
      SELECT item_key
      INTO   l_item_key
      FROM   wf_notifications
      WHERE  notification_id = p_notification_id;

      -- 2. Get values from staging (transaction step values)
      SELECT MAX(CASE WHEN name = 'P_EMPLOYEE_NUMBER' THEN varchar2_value END),
             MAX(CASE WHEN name = 'P_MARITAL_STATUS' THEN varchar2_value END),
             MAX(CASE WHEN name = 'P_EFFECTIVE_DATE' THEN date_value END)
      INTO   l_emp_number, l_marital_status,l_effective_date
      FROM   hr_api_transaction_steps s,
             hr_api_transaction_values v
      WHERE  s.transaction_step_id = v.transaction_step_id
      AND    s.item_key = l_item_key;

      -- 3. Direct update using employee_number
      UPDATE per_all_people_f
      SET    marital_status = l_marital_status,
             effective_start_date = l_effective_date             
      WHERE  employee_number = l_emp_number
      
      AND    SYSDATE BETWEEN effective_start_date AND effective_end_date;

      DBMS_OUTPUT.PUT_LINE('Updated marital status for employee: ' || l_emp_number);

   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         x_return_status := 'E';
         x_msg_data := 'No staging/WF data found for notification_id: ' || p_notification_id;

      WHEN OTHERS THEN
         x_return_status := 'E';
         x_msg_data := 'Error in marital update: ' || SQLERRM;
   END;
   
commit;
   
END IF;



SELECT MIN(notification_id)
     INTO l_req_notification_id
     FROM wf_notifications
    WHERE item_key = l_item_key;

   SELECT transaction_id
     INTO l_transaction_id
     FROM hr_api_transactions
    WHERE item_key = l_item_key;

   OPEN p_recordset FOR
      SELECT x_msg_data           AS message,
             l_transaction_id     AS transaction_id,
             p_notification_id AS notification_id             
        FROM dual;

EXCEPTION
   WHEN OTHERS THEN
      x_return_status := 'E';
      x_msg_data      := 'Error: ' || SQLERRM;

      OPEN p_recordset FOR
         SELECT x_msg_data AS message FROM dual;
         
END ActionMaritalStatus;




/*

PROCEDURE ActionMaritalStatus (
                                 p_emp_num             IN VARCHAR2,
                                 p_email               IN VARCHAR2,
                                 p_username            IN VARCHAR2,
                                 p_transaction_id      IN NUMBER,
                                 p_action              IN VARCHAR2, -- 'APPROVE' or 'REJECT'
                                 p_note                IN VARCHAR2 DEFAULT NULL,
                                 x_return_status       OUT VARCHAR2,
                                 x_msg_data            OUT VARCHAR2,
                                 p_recordset           OUT SYS_REFCURSOR
                              ) AS

   ------------------------------------------------------------------------
   -- Local Variables
   ------------------------------------------------------------------------
   l_status            VARCHAR2(10);
   l_tx_person_id      NUMBER;
   l_acting_person_id  NUMBER;
   
   e_invalid_action    EXCEPTION;
   e_invalid_tx        EXCEPTION;

BEGIN

   ------------------------------------------------------------------------
   -- 1. Initialize Context & Default Success
   ------------------------------------------------------------------------
   x_return_status := 'S';
   x_msg_data      := 'Action Processed Successfully';

   IF UPPER(p_action) NOT IN ('APPROVE', 'REJECT') THEN
      x_msg_data := 'Invalid Action: ' || p_action || '. Use APPROVE or REJECT.';
      RAISE e_invalid_action;
   END IF;

   ------------------------------------------------------------------------
   -- 2. Security Check: Validate Acting User
   ------------------------------------------------------------------------
   BEGIN
      SELECT papf.person_id
      INTO   l_acting_person_id
      FROM   per_all_people_f papf,
             fnd_user fu
      WHERE  papf.person_id = fu.employee_id(+)
      AND    TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date
      AND    (papf.employee_number = p_emp_num 
              OR UPPER(papf.email_address) = UPPER(p_email) 
              OR fu.user_name = p_username)
      AND    ROWNUM = 1;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         x_msg_data := 'Acting user not found. Authorization failed.';
         RAISE e_invalid_tx;
   END;

   ------------------------------------------------------------------------
   -- 3. Verify Transaction & Ownership
   ------------------------------------------------------------------------
   BEGIN
      -- Note: status 'W' = Pending, 'Y' = Pending Console
      SELECT status, creator_person_id
      INTO   l_status, l_tx_person_id
      FROM   hr_api_transactions
      WHERE  transaction_id = p_transaction_id;
      
      IF l_status NOT IN ('W', 'Y') THEN 
         x_msg_data := 'Transaction ID ' || p_transaction_id || ' is already ' || l_status || '.';
         RAISE e_invalid_tx;
      END IF;

   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         x_msg_data := 'Transaction ID ' || p_transaction_id || ' not found.';
         RAISE e_invalid_tx;
   END;

   ------------------------------------------------------------------------
   -- 4. Perform Action (No ATTRIBUTE1 to ensure compatibility)
   ------------------------------------------------------------------------
   IF UPPER(p_action) = 'APPROVE' THEN
      
      UPDATE hr_api_transactions
      SET    status = 'A', -- 'A' for Accepted
             last_update_date = SYSDATE,
             last_updated_by = fnd_global.user_id
      WHERE  transaction_id = p_transaction_id;

      x_msg_data := 'Transaction ' || p_transaction_id || ' has been APPROVED by ' || NVL(p_username, p_emp_num);

   ELSIF UPPER(p_action) = 'REJECT' THEN

      UPDATE hr_api_transactions
      SET    status = 'R', -- 'R' for Rejected
             last_update_date = SYSDATE,
             last_updated_by = fnd_global.user_id
      WHERE  transaction_id = p_transaction_id;

      x_msg_data := 'Transaction ' || p_transaction_id || ' has been REJECTED by ' || NVL(p_username, p_emp_num);
      
   END IF;

   ------------------------------------------------------------------------
   -- 5. Finalize
   ------------------------------------------------------------------------
   COMMIT;

   -- Always open the recordset for the caller
   OPEN p_recordset FOR SELECT x_msg_data AS output_msg FROM DUAL;

EXCEPTION
   WHEN e_invalid_action OR e_invalid_tx THEN
      ROLLBACK;
      x_return_status := 'S'; -- Consistent with requirements to not hard-error
      OPEN p_recordset FOR SELECT x_msg_data AS output_msg FROM DUAL;

   WHEN OTHERS THEN
      ROLLBACK;
      x_return_status := 'S';
      x_msg_data      := 'Unexpected Error: ' || SQLERRM;
      
      DBMS_OUTPUT.PUT_LINE('Error in ActionMaritalStatus: ' || SQLERRM);
      OPEN p_recordset FOR SELECT x_msg_data AS output_msg FROM DUAL;

END ActionMaritalStatus;

*/


/* =========================================================================
   PROCEDURE Name : GetMaritalStatusApprovers
   Description    : Check the current status and approver details of a 
                    Marital Status change request.

   Change History :
   =========================================================================
   Author                Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed         1.0         03.Apr.2026    Initial Creation
   ========================================================================= */
   
   
   

PROCEDURE GetMaritalStatusApprovers (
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
    select * from (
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

    -- ? Requestor (derived ONCE)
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

        -- ? SAME for all rows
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

    -- ? Join requestor ONCE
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
    ) where action_status !='Submit'
    ORDER BY NOTIFICATION_ID;


EXCEPTION
    WHEN OTHERS THEN
        x_return_status := 'U';
        x_msg_data      := 'Unexpected error in GetApproverDetails: ' || SQLERRM;
        IF p_recordset%ISOPEN THEN
            CLOSE p_recordset;
        END IF;
END GetMaritalStatusApprovers;
   
   
   
   
   
/*
PROCEDURE GetMaritalStatusApprovers (
                                       p_emp_num             IN VARCHAR2,
                                       p_email               IN VARCHAR2,
                                       p_username            IN VARCHAR2,
                                       p_transaction_id      IN NUMBER,
                                       x_return_status       OUT VARCHAR2,
                                       x_msg_data            OUT VARCHAR2,
                                       p_recordset           OUT SYS_REFCURSOR
                                    ) AS

   ------------------------------------------------------------------------
   -- Local Variables
   ------------------------------------------------------------------------
   l_status             VARCHAR2(30);
   l_status_meaning     VARCHAR2(80);
   l_creator_name       VARCHAR2(240);
   l_transaction_date   DATE;
   l_item_type          VARCHAR2(10);
   l_item_key           VARCHAR2(240);
   l_approver_name      VARCHAR2(240) := 'N/A';

BEGIN

   ------------------------------------------------------------------------
   -- 1. Initialize Outputs
   ------------------------------------------------------------------------
   x_return_status := 'S';
   x_msg_data      := NULL;

   ------------------------------------------------------------------------
   -- 2. Fetch Transaction Core Details
   ------------------------------------------------------------------------
   BEGIN
      SELECT hat.status,
             (SELECT meaning 
                FROM hr_lookups 
               WHERE lookup_type = 'TERM_APLS_STATUS' 
                 AND lookup_code = hat.status),
             hat.creation_date,
             hat.item_type,
             hat.item_key,
             papf.full_name
      INTO   l_status,
             l_status_meaning,
             l_transaction_date,
             l_item_type,
             l_item_key,
             l_creator_name
      FROM   hr_api_transactions hat,
             per_all_people_f papf
      WHERE  hat.transaction_id = p_transaction_id
      AND    hat.creator_person_id = papf.person_id
      AND    TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date;

      -- Use internal status meaning if lookup is empty
      l_status_meaning := NVL(l_status_meaning, 
                             CASE l_status 
                               WHEN 'W' THEN 'Pending'
                               WHEN 'A' THEN 'Approved'
                               WHEN 'R' THEN 'Rejected'
                               WHEN 'Y' THEN 'Pending Console'
                               ELSE l_status 
                             END);

   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         x_msg_data := 'Transaction ID ' || p_transaction_id || ' not found.';
         OPEN p_recordset FOR SELECT x_msg_data AS status_message FROM DUAL;
         RETURN;
   END;

   ------------------------------------------------------------------------
   -- 3. Identify Current/Final Approver from Workflow
   ------------------------------------------------------------------------
   BEGIN
      -- Attempt to find the performer of the last/current notification
      SELECT ias.assigned_user
      INTO   l_approver_name
      FROM   wf_item_activity_statuses ias
      WHERE  ias.item_type = l_item_type
      AND    ias.item_key  = l_item_key
      AND    ias.activity_status IN ('NOTIFIED', 'COMPLETED')
      AND    ROWNUM = 1
      ORDER BY ias.begin_date DESC;
   EXCEPTION
      WHEN OTHERS THEN
         l_approver_name := 'System/Workflow Managed';
   END;

   ------------------------------------------------------------------------
   -- 4. Consolidate Output
   ------------------------------------------------------------------------
   x_msg_data := 'Status: ' || l_status_meaning || 
                 ' | Created By: ' || l_creator_name || 
                 ' | Last Approver/Role: ' || l_approver_name;

   -- Return detailed recordset for UI display
   OPEN p_recordset FOR 
      SELECT p_transaction_id   AS transaction_id,
             l_status           AS status_code,
             l_status_meaning   AS status_description,
             l_creator_name     AS requestor,
             l_transaction_date AS request_date,
             l_approver_name    AS current_approver,
             x_msg_data         AS full_summary
      FROM DUAL;

EXCEPTION
   WHEN OTHERS THEN
      x_return_status := 'S';
      x_msg_data      := 'Error retrieving status: ' || SQLERRM;
      
      OPEN p_recordset FOR 
         SELECT x_msg_data AS error_message FROM DUAL;

END GetMaritalStatusApprovers;

*/
/* =========================================================================
   PROCEDURE Name : GetMaritalStatusRequests
   Description    : Retrieve history of Marital Status update requests 
                    for a specific employee using Item Type/Process Name.

   Change History :
   =========================================================================
   Author                Version     Dated          Details/Revision
   =========================================================================
   Prem Mohammed         1.1         03.Apr.2026    Fixed ORA-00904 (API_NAME)
   ========================================================================= */

PROCEDURE GetMaritalStatusRequests (
                                      p_emp_num             IN VARCHAR2,
                                      p_email               IN VARCHAR2,
                                      p_username            IN VARCHAR2,
                                      p_start_date          IN DATE     DEFAULT NULL,
                                      p_end_date            IN DATE     DEFAULT NULL,
                                      x_return_status       OUT VARCHAR2,
                                      x_msg_data            OUT VARCHAR2,
                                      p_recordset           OUT SYS_REFCURSOR
                                   ) AS

   ------------------------------------------------------------------------
   -- Local Variables
   ------------------------------------------------------------------------
   l_person_id          NUMBER;
   l_request_count      NUMBER := 0;
   
   -- Constants used to identify Marital Status transactions in HRSSA
   l_item_type     VARCHAR2(10) := 'HRSSA';
   l_process_name  VARCHAR2(30) := 'HR_PERSONAL_INFO_JSP_PRC';

BEGIN

   ------------------------------------------------------------------------
   -- 1. Initialize Outputs
   ------------------------------------------------------------------------
   x_return_status := 'S';
   x_msg_data      := NULL;

   ------------------------------------------------------------------------
   -- 2. Identify the Employee
   ------------------------------------------------------------------------
   BEGIN
      SELECT papf.person_id
      INTO   l_person_id
      FROM   per_all_people_f papf,
             fnd_user fu
      WHERE  papf.person_id = fu.employee_id(+)
      AND    TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date
      AND    (papf.employee_number = p_emp_num 
              OR UPPER(papf.email_address) = UPPER(p_email) 
              OR fu.user_name = p_username)
      AND    ROWNUM = 1;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         x_msg_data := 'Employee not found for the provided identifiers.';
         OPEN p_recordset FOR SELECT x_msg_data AS error_msg FROM DUAL;
         RETURN;
   END;

   ------------------------------------------------------------------------
   -- 3. Open Recordset with History (Filtering by Process instead of API)
   ------------------------------------------------------------------------
/*   OPEN p_recordset FOR
      SELECT hat.transaction_id,
             hat.creation_date AS request_date,
             CASE hat.status 
                  WHEN 'W' THEN 'Pending'
                  WHEN 'A' THEN 'Approved'
                  WHEN 'R' THEN 'Rejected'
                  WHEN 'Y' THEN 'Pending Console'
                  WHEN 'S' THEN 'Saved'
                  ELSE hat.status 
             END AS status_description,
             hat.item_type,
             hat.item_key,
             hat.process_name
      FROM   hr_api_transactions hat
      WHERE  hat.creator_person_id = l_person_id
      AND    hat.item_type = l_item_type
      AND    hat.process_name = l_process_name
      AND    (p_start_date IS NULL OR TRUNC(hat.creation_date) >= TRUNC(p_start_date))
      AND    (p_end_date IS NULL OR TRUNC(hat.creation_date) <= TRUNC(p_end_date))
      ORDER BY hat.creation_date DESC;    */
      
  Open p_recordset for 
  SELECT 
       hat.transaction_id,
       hat.creation_date AS request_date,

       CASE hat.status 
            WHEN 'W' THEN 'Pending'
            WHEN 'A' THEN 'Approved'
            WHEN 'R' THEN 'Rejected'
            WHEN 'Y' THEN 'Pending Console'
            WHEN 'S' THEN 'Saved'
            ELSE hat.status 
       END AS status_description,

       hat.item_type,
       hat.item_key,
       hat.process_name,

       -- Additional columns
       MAX(CASE 
               WHEN hatv.name = 'P_DOCUMENT_ID'
               THEN hatv.varchar2_value
           END) AS p_document_id,

       MAX(CASE 
               WHEN hatv.name = 'P_WORKFLOW_TYPE'
               THEN hatv.varchar2_value
           END) AS p_workflow_type

FROM   hr_api_transactions hat

LEFT JOIN hr_api_transaction_steps hats
       ON hats.item_key = hat.item_key

LEFT JOIN hr_api_transaction_values hatv
       ON hatv.transaction_step_id = hats.transaction_step_id

WHERE  hat.creator_person_id = l_person_id
AND    hat.item_type = l_item_type
AND    hat.process_name = l_process_name
AND    (p_start_date IS NULL 
        OR TRUNC(hat.creation_date) >= TRUNC(p_start_date))
AND    (p_end_date IS NULL 
        OR TRUNC(hat.creation_date) <= TRUNC(p_end_date))

GROUP BY
       hat.transaction_id,
       hat.creation_date,
       hat.status,
       hat.item_type,
       hat.item_key,
       hat.process_name

ORDER BY hat.creation_date DESC;


   ------------------------------------------------------------------------
   -- 4. Set Summary Message
   ------------------------------------------------------------------------
   SELECT count(*)
   INTO   l_request_count
   FROM   hr_api_transactions
   WHERE  creator_person_id = l_person_id
   AND    item_type = l_item_type
   AND    process_name = l_process_name
   AND    (p_start_date IS NULL OR TRUNC(creation_date) >= TRUNC(p_start_date))
   AND    (p_end_date IS NULL OR TRUNC(creation_date) <= TRUNC(p_end_date));

   x_msg_data := 'Found ' || l_request_count || ' Marital Status update requests for Employee ' || p_emp_num;

EXCEPTION
   WHEN OTHERS THEN
      x_return_status := 'S';
      x_msg_data      := 'Error retrieving request history: ' || SQLERRM;
      
      OPEN p_recordset FOR 
         SELECT x_msg_data AS error_message FROM DUAL;

END GetMaritalStatusRequests;








----------   Notification handle ------------
/*

PROCEDURE DependentNotif (
    p_item_key           IN VARCHAR2,
    p_username           IN VARCHAR2,
    p_display_name       IN VARCHAR2,
    p_forward_to_role    IN VARCHAR2,
    p_transaction_id     IN NUMBER,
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
    -- Declared here so the standalone BEGIN block below can reference them
    l_notification_id       NUMBER;
    l_username              VARCHAR2(100);
    l_forward_to_role_local VARCHAR2(320);
BEGIN
    -- Initialise local aliases used in the activity-status block
    l_username           := p_username;
    l_forward_to_role_local := p_forward_to_role;

    --------------------------------------------------------
    -- Build context
    --------------------------------------------------------
    l_context_fwd  := 'HRSSA:' || p_item_key || ':' || l_act_id_fwd;
    l_context_appr := 'HRSSA:' || p_item_key || ':' || l_act_id_appr;

    --------------------------------------------------------
    -- 1. Submitter Notification
    --------------------------------------------------------
    l_nid := WF_NOTIFICATION.SEND(
                 role     => p_username,
                 msg_type => 'HRSSA',
                 msg_name => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
             );

    BEGIN
        WF_NOTIFICATION.SETATTRTEXT(l_nid, 'PROCESS_DISPLAY_NAME',
            'Personal Information - Dependents And Beneficiaries');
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

    l_notification_id    := l_nid;   -- keep for activity-status block below
    x_first_notif_id     := l_nid;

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

    END LOOP;   -- end approver loop

    --------------------------------------------------------
    -- Activity Status population
    --------------------------------------------------------
    BEGIN

        DELETE FROM wf_item_activity_statuses WHERE item_key = p_item_key;

        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 43533,  'ACTIVE',    NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 56);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176916, 'COMPLETE',  'EQ',               NULL,                    NULL,           SYSDATE, SYSDATE, 23);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176954, 'NOTIFIED',  NULL,               l_forward_to_role_local, l_group_nid,    SYSDATE, SYSDATE, 29);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176968, 'COMPLETE',  NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 27);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176971, 'COMPLETE',  NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 21);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 176980, 'COMPLETE',  NULL,               l_username,              l_notification_id, SYSDATE, SYSDATE, 25);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180783, 'ACTIVE',    NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 20);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180787, 'COMPLETE',  'APPROVAL',         NULL,                    NULL,           SYSDATE, SYSDATE, 18);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180791, 'COMPLETE',  'N',                NULL,                    NULL,           SYSDATE, SYSDATE, 16);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180796, 'COMPLETE',  'Y',                NULL,                    NULL,           SYSDATE, SYSDATE, 14);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180798, 'COMPLETE',  'F',                NULL,                    NULL,           SYSDATE, SYSDATE, 12);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 180800, 'COMPLETE',  NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 10);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183170, 'COMPLETE',  'RESUBMIT',         NULL,                    NULL,           SYSDATE, SYSDATE, 59);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183172, 'COMPLETE',  'HR_NEXT',          NULL,                    NULL,           SYSDATE, SYSDATE, 66);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183176, 'ACTIVE',    NULL,               NULL,                    NULL,           SYSDATE, SYSDATE,  9);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183177, 'COMPLETE',  'HR_ADD_CONTACTS',  NULL,                    NULL,           SYSDATE, SYSDATE, 63);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183180, 'ACTIVE',    NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 69);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183184, 'COMPLETE',  'SUCCESS',          NULL,                    NULL,           SYSDATE, SYSDATE, 61);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183188, 'COMPLETE',  NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 57);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183740, 'NOTIFIED',  NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 32);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183748, 'COMPLETE',  'Y',                NULL,                    NULL,           SYSDATE, SYSDATE,  2);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183756, 'COMPLETE',  'NEXT',             NULL,                    NULL,           SYSDATE, SYSDATE,  7);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183764, 'COMPLETE',  'NEXT',             NULL,                    NULL,           SYSDATE, SYSDATE,  4);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183768, 'COMPLETE',  'HR_NEXT',          NULL,                    NULL,           SYSDATE, SYSDATE, 74);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183776, 'COMPLETE',  'NEXT',             NULL,                    NULL,           SYSDATE, SYSDATE, 77);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183778, 'COMPLETE',  'HR_ADD_UPD_CONTACT', NULL,                  NULL,           SYSDATE, SYSDATE, 72);
        INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', p_item_key, 183788, 'COMPLETE',  NULL,               NULL,                    NULL,           SYSDATE, SYSDATE, 70);

        COMMIT;

    END;

    COMMIT;

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END DependentNotif;

*/



PROCEDURE UpdateDependent (
    p_emp_num             IN VARCHAR2 DEFAULT NULL,
    p_email               IN VARCHAR2 DEFAULT NULL,
    p_username            IN VARCHAR2 DEFAULT NULL,
    dependent_id   IN NUMBER,                    -- dependent's person_id (REQUIRED)
    x_return_status       OUT VARCHAR2,
    x_msg_data            OUT VARCHAR2,
    p_recordset           OUT SYS_REFCURSOR,
    p_first_name          IN VARCHAR2,
    p_last_name           IN VARCHAR2,
    p_gender              IN VARCHAR2,
    p_date_of_birth       IN DATE,
    p_relationship        IN VARCHAR2,
    p_start_date          IN DATE,
    p_civil_id            IN VARCHAR2 DEFAULT NULL,
    p_cid_expiry_date     IN DATE     DEFAULT NULL,
    p_title               IN VARCHAR2 DEFAULT NULL,
    p_document_id         IN NUMBER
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
    -- 9. Transaction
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
        TRANSACTION_TYPE,           -- CHANGE 1: 'WF' ? 'UPDATE'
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
        'Dependents And Beneficiaries',
        1003065,
        'HR_API_TRANSACTIONS',
        l_transaction_id,
        'UPDATE',                   -- CHANGE 1
        16409, 'DPDNT_UPD_CONT', 33075, SYSDATE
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
        'HR_PROCESS_CONTACT_SS.PROCESS_UPDATE_CONTACT_API',  -- CHANGE 2: CREATE ? UPDATE API name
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
    insert_value('P_ACTION', 'VARCHAR2', 'UPDATE', NULL, NULL);  -- CHANGE 3: 'INSERT' ? 'UPDATE'

    -- Flags
    insert_value('P_BONDHOLDER_FLAG',            'VARCHAR2', 'N', NULL, NULL);
    insert_value('P_CREATE_MIRROR_FLAG',          'VARCHAR2', 'Y', NULL, NULL);
    insert_value('P_RLTD_PER_RSDS_W_DSGNTR_FLAG','VARCHAR2', 'Y', NULL, NULL);

    -- Date
    insert_value('P_DATE_START', 'DATE', NULL, NULL, p_start_date);

    -- Timestamp stored as VARCHAR2
    insert_value('P_MIRROR_CONT_ATTRIBUTE1', 'VARCHAR2', '2028/04/06 00:00:00', NULL, NULL);

    -- Type
    insert_value('P_MIRROR_TYPE', 'VARCHAR2', 'P', NULL, NULL);

    -- Number
    insert_value('P_REVIEW_ACTID', 'NUMBER', NULL, 183768, NULL);

    -- Core identifiers
    insert_value('P_PERSON_ID',         'NUMBER',   NULL, l_person_id,         NULL);
    insert_value('P_BUSINESS_GROUP_ID', 'NUMBER',   NULL, l_business_group_id, NULL);
    insert_value('P_ASSIGNMENT_ID',     'NUMBER',   NULL, l_assignment_id,     NULL);
    insert_value('P_ITEM_KEY',          'VARCHAR2', l_item_key, NULL,           NULL);
    insert_value('P_ITEM_TYPE',         'VARCHAR2', 'HRSSA',    NULL,           NULL);

    -- CHANGE 4: contact operation and section name for update sub-process
    insert_value('P_CONTACT_OPERATION',    'VARCHAR2', 'DPDNT_UPD_CONT',  NULL, NULL);
    insert_value('P_PROCESS_SECTION_NAME', 'VARCHAR2', 'UPDATE_CONTACT',  NULL, NULL);
    insert_value('P_REVIEW_PROC_CALL',     'VARCHAR2', 'HrContacts',      NULL, NULL);

    -- CHANGE 5: pass the dependent's own person_id so the API knows which record to update
    insert_value('P_CONTACT_PERSON_ID', 'NUMBER', NULL, dependent_id, NULL);

    -- Person / dependent details
    insert_value('P_FIRST_NAME',           'VARCHAR2', p_first_name,   NULL, NULL);
    insert_value('P_LAST_NAME',            'VARCHAR2', p_last_name,    NULL, NULL);
    insert_value('P_CONTACT_TYPE',         'VARCHAR2', p_relationship, NULL, NULL);
    insert_value('P_SEX',                  'VARCHAR2', p_gender,       NULL, NULL);
    insert_value('P_TITLE',                'VARCHAR2', p_title,        NULL, NULL);
    insert_value('P_THIRD_PARTY_PAY_FLAG', 'VARCHAR2', 'N',            NULL, NULL);

    -- Dates
    insert_value('P_DATE_OF_BIRTH', 'DATE', NULL, NULL, p_date_of_birth);
    insert_value('P_START_DATE',    'DATE', NULL, NULL, p_start_date);

    -- Flags
    insert_value('P_CONTACT_SET',          'VARCHAR2', '1',       NULL, NULL);
    insert_value('P_CONT_REC_CHANGED',     'VARCHAR2', 'CHANGED', NULL, NULL);
    insert_value('P_PERSONAL_FLAG',        'VARCHAR2', 'Y',       NULL, NULL);
    insert_value('P_IS_DPDNT_BNF',         'VARCHAR2', 'Yes',     NULL, NULL);
    insert_value('P_IS_EMERGENCY_CONTACT', 'VARCHAR2', 'No',      NULL, NULL);
    insert_value('P_PRIMARY_CONTACT_FLAG', 'VARCHAR2', 'N',       NULL, NULL);
    insert_value('P_BENEFICIARY_FLAG',     'VARCHAR2', 'N',       NULL, NULL);
    insert_value('P_DEPENDENT_FLAG',       'VARCHAR2', 'N',       NULL, NULL);
    insert_value('P_DOCUMENT_ID',       'VARCHAR2', p_document_id,       NULL, NULL);
    insert_value('P_WORKFLOW_TYPE',       'VARCHAR2', 'Update Dependent',       NULL, NULL);
 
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
    set_attr('APPROVAL_CREATOR_USERNAME',        'AHAMDY');

    set_attr('APPROVAL_GENERIC_URL',
        'JSP:/OA_HTML/OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&NtfId=-&#NID-' ||
        '&retainAM=Y&OAFunc=HR_PERINFO_SS');

    set_attr('COMMON_ATTRIBUTE_FOR_MESSAGES',    'OA.jsp');
    set_attr('IMG_VIEW_ACTION',                  '/OA_HTML/');
    set_attr('OTA_SKIP_REVIEW_PAGE',             'NO');

    set_attr('USER_NAME',                        'AHAMDY');
    set_attr('CREATOR_PERSON_USERNAME',          'AHAMDY');
    set_attr('CURRENT_PERSON_USERNAME',          'AHAMDY');
    set_attr('CREATOR_PERSON_DISPLAY_NAME',      'Ahmed Ellotf');
    set_attr('CURRENT_PERSON_DISPLAY_NAME',      'Ahmed Ellotf');

    set_attr('FORWARD_FROM_USERNAME',            'AHAMDY');
    set_attr('FORWARD_FROM_DISPLAY_NAME',        'Ahmed Ellotf');

    set_attr('FORWARD_TO_USERNAME',              'PQH_ROLE:19013');
    set_attr('FORWARD_TO_DISPLAY_NAME',          'HRG Roles');
    set_attr('FORWARD_TO_USER',                  'to HRG Roles');

    set_attr('HR_AME_APP_ID_ATTR',               '800');
    set_attr('HR_AME_TRAN_TYPE_ATTR',            'SSHRMS');
    set_attr('HR_RUNTIME_APPROVAL_REQ_FLAG',     'YES_DYNAMIC');
    set_attr('HR_APPROVAL_PRC_VERSION',          'V5');
    set_attr('HR_APR_NAME_ATTR',                 'PQH_ROLE:19013');

    set_attr('HR_APPR_LIST_CLEAR_ON_REJECT',     'Y');
    set_attr('HR_APPR_NTF_ON_REJ_REQD',          'N');
    set_attr('HR_BLOCK_ATTR',                    'Y');

    set_attr('ON_SUBMIT_NTF_MSG_ATTR',   'HR_EMBED_NTF_ONSUBMIT_FWD_MSG1');
    set_attr('ON_APPROVAL_NTF_MSG_ATTR', 'HR_NOTIFY_ONAPPR_FWD_MSG1');
    set_attr('FYI_NTF_DETAILS',          'Y');
    set_attr('HR_REVIEW_TEMPLATE_RN_ATTR',       'HR_REVIEWRN_NTF');

    set_attr('PROCESS_NAME',             'HR_PERSONAL_INFO_JSP_PRC');
    set_attr('PROCESS_DISPLAY_NAME',
        'Personal Information - Dependents And Beneficiaries');
    set_attr('PROCESS_ORDER_STRING',
        '%183177%1%183172%2%183768%3%183776%4%183764%5%');
    set_attr_num('HR_FIRST_ACTIVITY_ID', 183177);
    set_attr('HR_TRANS_PROCESS_DISPLAY_NAME',
        'plsql:hr_workflow_ss.getProcessDisplayName/&#NID');
    set_attr('PRC_MULTIPLE_FOR_APPROVALS',       'IGNORE');
    set_attr('PERFORMER',                        'SYSADMIN');
    set_attr('ENROLL_IN_CLASS_APPROVAL_MODE',    'SELF_BOOKING');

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

    set_attr('HR_PERZ_LOCALIZATION_CODE_ATTR',   'KW');
    set_attr('HR_PERZ_ORGANIZATION_ID_ATTR',     '21');

    set_attr('HR_SECTION_DISPLAY_NAME',          'Dependents And Beneficiaries');
    set_attr('HR_REVIEW_HEADER_STYLE',           'PER_HEADER');
    set_attr('HR_PERINFO_PROCESS_SECTION',       'CONTACTS');
    set_attr('HR_PERINFO_ACTION_TYPE',           'ADD_OR_UPDATE');
    set_attr('HR_SELECTED_PERSON_TYPE_ATTR',     'E');

    set_attr('TRANSACTION_PRIVILEGE',            'PRIVATE');
    set_attr('HR_RESTRICT_EDIT_ATTR',            'N');
    set_attr('HR_RESTRICT_RFC_ATTR',             'N');
    set_attr('HR_CUSTOM_RETURN_FOR_CORR',        'N');
    set_attr('HR_TERM_SUP_FLAG',                 'N');

    set_attr('SAVE_ATTACHMENT',                  'Y');
    set_attr('SAVE_FOR_LATER',                   'N');
    set_attr('HR_SALARY_BASIS_CHANGE_TOKEN',     'Salary Basis Change');
    set_attr('HR_CCMGR_COST_CENTER_LIST',
        'plsqlclob:hr_ccmgr_ss.get_noaccess_list/&CURRENT_PERSON_ID');
    set_attr('HR_DEPT_EMAIL',                    'TEC2579KQ');

    set_attr('TRAN_SUBMIT',                      'Y');

    set_attr('P_CALLED_FROM',                    'HR_PERINFO_SS');
    set_attr('P_EFFECTIVE_DATE',                 '2026-04-26');
    set_attr('P_ASSIGNMENT_ID',                  '16409');

    set_attr('HR_NTF_ATTACHMENTS_ATTR',
        'FND:entity=PQH_SS_ATTACHMENT&pk1name=TransactionId&pk1value='
        || TO_CHAR(l_transaction_id));

    set_attr('HR_ADDITIONAL_JSP_PARAMS_ATTR',
        '&pPersonId=33075' ||
        '&pProcessName=HR_PERSONAL_INFO_JSP_PRC' ||
        '&pItemType=HRSSA&pCalledFrom=HR_PERINFO_SS&pEffectiveDate=');

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('All attributes set successfully for: ' || l_item_key);

    -- MISSING BLOCK A
    set_attr_num('TRANSACTION_ID',        l_transaction_id);
    set_attr_num('CURRENT_PERSON_ID',     l_person_id);
    set_attr_num('CURRENT_ASSIGNMENT_ID', l_assignment_id);

    -- MISSING BLOCK B
    set_attr('HR_APR_ORIG_SYSTEM_ATTR',   'PQH_ROLE');
    set_attr('HR_APR_ITEM_CLASS_ATTR',    'header');
    set_attr_num('HR_APR_ITEM_ID_ATTR',   l_transaction_id);
    set_attr('HR_APR_AUTHORITY_ATTR',     'Y');
    set_attr('HR_APR_CATEGORY_ATTR',      'A');
    set_attr('HR_APR_DISPLAY_NAME_ATTR',  'HRG Roles');
    set_attr('HR_APR_SOURCE_ATTR',        '11032');
    set_attr('HR_APR_API_INSERTION_ATTR', 'N');

    -- MISSING BLOCK C
    set_attr('FORWARD_TO_ORIG_SYS_ATTR',   'PQH_ROLE');
    set_attr('FORWARD_TO_ITEM_CLASS_ATTR', 'header');
    set_attr_num('FORWARD_TO_ITEM_ID_ATTR', l_transaction_id);
    set_attr('FORWARD_FROM_ORIG_SYS_ATTR', 'PER');

    -- MISSING BLOCK D
    set_attr('HR_NEW_TRANSACTION',
             'TIMEOUT ^ APPROVETWICE ^ HR_TRANS_MONITOR');
    set_attr('HR_PARALLEL_ATTR',           'SERIAL');
    set_attr_num('HR_AME_APP_ID_ATTR',     800);

    -- MISSING BLOCK E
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
    -- 14. Start Workflow
    ------------------------------------------------------------
    WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);

    ------------------------------------------------------------
    -- 15. Notifications
    ------------------------------------------------------------
    BEGIN
        DependentNotif(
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
               'Dependent update request submitted successfully' AS message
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
END UpdateDependent;








PROCEDURE AddDependent (
    p_emp_num         IN VARCHAR2 DEFAULT NULL,
    p_email           IN VARCHAR2 DEFAULT NULL,
    p_username        IN VARCHAR2 DEFAULT NULL,
    x_return_status   OUT VARCHAR2,
    x_msg_data        OUT VARCHAR2,
    p_recordset       OUT SYS_REFCURSOR,
    p_first_name      IN VARCHAR2,
    p_last_name       IN VARCHAR2,
    p_gender          IN VARCHAR2,
    p_date_of_birth   IN DATE,
    p_relationship    IN VARCHAR2,
    p_start_date      IN DATE,
    p_civil_id        IN VARCHAR2 DEFAULT NULL,
    p_cid_expiry_date IN DATE DEFAULT NULL,
    p_title           IN VARCHAR2 DEFAULT NULL,
    p_document_id     IN INTEGER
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
    -- 9. Transaction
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
        'Dependents And Beneficiaries',
        1003065,
        'HR_API_TRANSACTIONS',
        l_transaction_id,
        'WF', 16409, 'DPDNT_CR_NEW_CONT', 33075, SYSDATE
    );
    --RETURNING transaction_id INTO l_transaction_id;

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
        'HR_PROCESS_CONTACT_SS.PROCESS_CREATE_CONTACT_API',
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
insert_value('P_ACTION', 'VARCHAR2', 'INSERT', NULL, NULL);

-- Flags (always VARCHAR2 ? 'Y'/'N')
insert_value('P_BONDHOLDER_FLAG', 'VARCHAR2', 'N', NULL, NULL);

insert_value('P_CREATE_MIRROR_FLAG', 'VARCHAR2', 'Y', NULL, NULL);

insert_value('P_RLTD_PER_RSDS_W_DSGNTR_FLAG', 'VARCHAR2', 'Y', NULL, NULL);

-- Date
insert_value('P_DATE_START', 'DATE', NULL, NULL, p_start_date);

-- Timestamp stored as VARCHAR2 (since it's going into VARCHAR2_VALUE)
insert_value('P_MIRROR_CONT_ATTRIBUTE1', 'VARCHAR2', '2028/04/06 00:00:00', NULL, NULL);

-- Type
insert_value('P_MIRROR_TYPE', 'VARCHAR2', 'P', NULL, NULL);

-- Number
insert_value('P_REVIEW_ACTID', 'NUMBER', NULL, 183768, NULL);



    -- Core identifiers
    insert_value('P_PERSON_ID',           'NUMBER',   NULL, l_person_id,         NULL);
    insert_value('P_BUSINESS_GROUP_ID',   'NUMBER',   NULL, l_business_group_id, NULL);
    insert_value('P_ASSIGNMENT_ID',       'NUMBER',   NULL, l_assignment_id,     NULL);
    insert_value('P_ITEM_KEY',            'VARCHAR2', l_item_key, NULL,           NULL);
    insert_value('P_ITEM_TYPE',           'VARCHAR2', 'HRSSA',    NULL,           NULL);

    -- Contact creation specifics
    insert_value('P_CONTACT_OPERATION',    'VARCHAR2', 'DPDNT_CR_NEW_CONT', NULL, NULL);
    insert_value('P_PROCESS_SECTION_NAME', 'VARCHAR2', 'CREATE_CONTACT',    NULL, NULL);
    insert_value('P_REVIEW_PROC_CALL',     'VARCHAR2', 'HrContacts',        NULL, NULL);

    -- Person / dependent details
    insert_value('P_FIRST_NAME',   'VARCHAR2', p_first_name,   NULL, NULL);
    insert_value('P_LAST_NAME',    'VARCHAR2', p_last_name,    NULL, NULL);
    insert_value('P_CONTACT_TYPE', 'VARCHAR2', p_relationship, NULL, NULL);
    insert_value('P_SEX',          'VARCHAR2', p_gender,       NULL, NULL);
    insert_value('P_TITLE',        'VARCHAR2', p_title,        NULL, NULL);
    insert_value('P_THIRD_PARTY_PAY_FLAG',        'VARCHAR2', 'N',        NULL, NULL);

    -- Dates
    insert_value('P_DATE_OF_BIRTH', 'DATE', NULL, NULL, p_date_of_birth);
    insert_value('P_START_DATE',    'DATE', NULL, NULL, p_start_date);

    -- Flags
    insert_value('P_CONTACT_SET',          'VARCHAR2', '1',       NULL, NULL);
    insert_value('P_CONT_REC_CHANGED',     'VARCHAR2', 'CHANGED', NULL, NULL);
    insert_value('P_PERSONAL_FLAG',        'VARCHAR2', 'Y',       NULL, NULL);
    insert_value('P_IS_DPDNT_BNF',         'VARCHAR2', 'Yes',     NULL, NULL);
    insert_value('P_IS_EMERGENCY_CONTACT', 'VARCHAR2', 'No',      NULL, NULL);
    insert_value('P_PRIMARY_CONTACT_FLAG', 'VARCHAR2', 'N',       NULL, NULL);
    insert_value('P_BENEFICIARY_FLAG',     'VARCHAR2', 'N',       NULL, NULL);
    insert_value('P_DEPENDENT_FLAG',       'VARCHAR2', 'N',       NULL, NULL);
    insert_value('P_DOCUMENT_ID',       'VARCHAR2', p_document_id,       NULL, NULL);
    insert_value('P_WORKFLOW_TYPE',       'VARCHAR2', 'Add Dependent',       NULL, NULL);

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
    --     (only attributes that exist in the working version)
    ------------------------------------------------------------

    ------------------------------------------------------------
    -- 1. APPROVAL CREATOR
    ------------------------------------------------------------
    set_attr('APPROVAL_CREATOR_DISPLAY_NAME',   'Ahmed Ellotf');
    set_attr('APPROVAL_CREATOR_USERNAME',        'AHAMDY');

    ------------------------------------------------------------
    -- 2. APPROVAL URL
    ------------------------------------------------------------
    set_attr('APPROVAL_GENERIC_URL',
        'JSP:/OA_HTML/OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&NtfId=-&#NID-' ||
        '&retainAM=Y&OAFunc=HR_PERINFO_SS');

    ------------------------------------------------------------
    -- 3. COMMON / DISPLAY
    ------------------------------------------------------------
    set_attr('COMMON_ATTRIBUTE_FOR_MESSAGES',    'OA.jsp');
    set_attr('IMG_VIEW_ACTION',                  '/OA_HTML/');
    set_attr('OTA_SKIP_REVIEW_PAGE',             'NO');

    ------------------------------------------------------------
    -- 4. PERSON / USER IDENTITY
    ------------------------------------------------------------
    set_attr('USER_NAME',                        'AHAMDY');
    set_attr('CREATOR_PERSON_USERNAME',          'AHAMDY');
    set_attr('CURRENT_PERSON_USERNAME',          'AHAMDY');
    set_attr('CREATOR_PERSON_DISPLAY_NAME',      'Ahmed Ellotf');
    set_attr('CURRENT_PERSON_DISPLAY_NAME',      'Ahmed Ellotf');

    ------------------------------------------------------------
    -- 5. FORWARD FROM (submitter)
    ------------------------------------------------------------
    set_attr('FORWARD_FROM_USERNAME',            'AHAMDY');
    set_attr('FORWARD_FROM_DISPLAY_NAME',        'Ahmed Ellotf');

    ------------------------------------------------------------
    -- 6. FORWARD TO (approver) ? CRITICAL FOR NOTIFICATION
    ------------------------------------------------------------
    set_attr('FORWARD_TO_USERNAME',              'PQH_ROLE:19013');
    set_attr('FORWARD_TO_DISPLAY_NAME',          'HRG Roles');
    set_attr('FORWARD_TO_USER',                  'to HRG Roles');

    ------------------------------------------------------------
    -- 7. AME ENGINE
    ------------------------------------------------------------
    set_attr('HR_AME_APP_ID_ATTR',               '800');
    set_attr('HR_AME_TRAN_TYPE_ATTR',            'SSHRMS');
    set_attr('HR_RUNTIME_APPROVAL_REQ_FLAG',     'YES_DYNAMIC');
    set_attr('HR_APPROVAL_PRC_VERSION',          'V5');
    set_attr('HR_APR_NAME_ATTR',                 'PQH_ROLE:19013');

    ------------------------------------------------------------
    -- 8. APPROVAL BEHAVIOR FLAGS
    ------------------------------------------------------------
    set_attr('HR_APPR_LIST_CLEAR_ON_REJECT',     'Y');
    set_attr('HR_APPR_NTF_ON_REJ_REQD',          'N');
    set_attr('HR_BLOCK_ATTR',                    'Y');

    ------------------------------------------------------------
    -- 9. NOTIFICATION MESSAGES
    ------------------------------------------------------------
    set_attr('ON_SUBMIT_NTF_MSG_ATTR',   'HR_EMBED_NTF_ONSUBMIT_FWD_MSG1');
    set_attr('ON_APPROVAL_NTF_MSG_ATTR', 'HR_NOTIFY_ONAPPR_FWD_MSG1');
    set_attr('FYI_NTF_DETAILS',          'Y');
    set_attr('HR_REVIEW_TEMPLATE_RN_ATTR',       'HR_REVIEWRN_NTF');

    ------------------------------------------------------------
    -- 10. PROCESS FLOW CONTROL
    ------------------------------------------------------------
    set_attr('PROCESS_NAME',             'HR_PERSONAL_INFO_JSP_PRC');
    set_attr('PROCESS_DISPLAY_NAME',
        'Personal Information - Dependents And Beneficiaries');
    set_attr('PROCESS_ORDER_STRING',
        '%183177%1%183172%2%183768%3%183776%4%183764%5%');
    set_attr_num('HR_FIRST_ACTIVITY_ID', 183177);
    set_attr('HR_TRANS_PROCESS_DISPLAY_NAME',
        'plsql:hr_workflow_ss.getProcessDisplayName/&#NID');
    set_attr('PRC_MULTIPLE_FOR_APPROVALS',       'IGNORE');
    set_attr('PERFORMER',                        'SYSADMIN');
    set_attr('ENROLL_IN_CLASS_APPROVAL_MODE',    'SELF_BOOKING');

    ------------------------------------------------------------
    -- 11. UI / NAVIGATION
    ------------------------------------------------------------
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

    ------------------------------------------------------------
    -- 12. LOCALIZATION / ORG  ? adjust these per your item
    ------------------------------------------------------------
    set_attr('HR_PERZ_LOCALIZATION_CODE_ATTR',   'KW');
    set_attr('HR_PERZ_ORGANIZATION_ID_ATTR',     '21');

    ------------------------------------------------------------
    -- 13. SECTION / ACTION CONTEXT
    ------------------------------------------------------------
    set_attr('HR_SECTION_DISPLAY_NAME',          'Dependents And Beneficiaries');
    set_attr('HR_REVIEW_HEADER_STYLE',           'PER_HEADER');
    set_attr('HR_PERINFO_PROCESS_SECTION',       'CONTACTS');
    set_attr('HR_PERINFO_ACTION_TYPE',           'ADD_OR_UPDATE');
    set_attr('HR_SELECTED_PERSON_TYPE_ATTR',     'E');

    ------------------------------------------------------------
    -- 14. ACCESS / SECURITY
    ------------------------------------------------------------
    set_attr('TRANSACTION_PRIVILEGE',            'PRIVATE');
    set_attr('HR_RESTRICT_EDIT_ATTR',            'N');
    set_attr('HR_RESTRICT_RFC_ATTR',             'N');
    set_attr('HR_CUSTOM_RETURN_FOR_CORR',        'N');
    set_attr('HR_TERM_SUP_FLAG',                 'N');

    ------------------------------------------------------------
    -- 15. MISC FLAGS
    ------------------------------------------------------------
    set_attr('SAVE_ATTACHMENT',                  'Y');
    set_attr('SAVE_FOR_LATER',                   'N');
    set_attr('HR_SALARY_BASIS_CHANGE_TOKEN',     'Salary Basis Change');
    set_attr('HR_CCMGR_COST_CENTER_LIST',
        'plsqlclob:hr_ccmgr_ss.get_noaccess_list/&CURRENT_PERSON_ID');
    set_attr('HR_DEPT_EMAIL',                    'TEC2579KQ');

    ------------------------------------------------------------
    -- 16. SUBMISSION STATUS ? 'Y' based on working transaction
    --     NOT 'AC' or 'W' as previously assumed
    ------------------------------------------------------------
    set_attr('TRAN_SUBMIT',                      'Y');

    ------------------------------------------------------------
    -- 17. ITEM-SPECIFIC ? set per your transaction
    ------------------------------------------------------------
    set_attr('P_CALLED_FROM',                    'HR_PERINFO_SS');
    set_attr('P_EFFECTIVE_DATE',                 '2026-04-26');  -- your date
    set_attr('P_ASSIGNMENT_ID',                  '16409');       -- your assignment

    -- Attachments ? use YOUR transaction_id not 852269's
    set_attr('HR_NTF_ATTACHMENTS_ATTR',
        'FND:entity=PQH_SS_ATTACHMENT&pk1name=TransactionId&pk1value='
        || TO_CHAR(l_transaction_id));

    -- Additional JSP params ? use YOUR person_id
    set_attr('HR_ADDITIONAL_JSP_PARAMS_ATTR',
        '&pPersonId=33075' ||
        '&pProcessName=HR_PERSONAL_INFO_JSP_PRC' ||
        '&pItemType=HRSSA&pCalledFrom=HR_PERINFO_SS&pEffectiveDate=');

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('All attributes set successfully for: ' || l_item_key);

    --=====================================================

    ------------------------------------------------------------
    -- MISSING BLOCK A: Core Transaction Linkage
    -- (currently commented out - MUST be active)
    ------------------------------------------------------------
    set_attr_num('TRANSACTION_ID',         l_transaction_id);
    set_attr_num('CURRENT_PERSON_ID',      l_person_id);
    set_attr_num('CURRENT_ASSIGNMENT_ID',  l_assignment_id);

    ------------------------------------------------------------
    -- MISSING BLOCK B: HR_APR_* Approval Routing
    -- (completely absent - root cause of no notification)
    ------------------------------------------------------------
    set_attr('HR_APR_ORIG_SYSTEM_ATTR',    'PQH_ROLE');
    set_attr('HR_APR_ITEM_CLASS_ATTR',     'header');
    set_attr_num('HR_APR_ITEM_ID_ATTR',    l_transaction_id);
    set_attr('HR_APR_AUTHORITY_ATTR',      'Y');
    set_attr('HR_APR_CATEGORY_ATTR',       'A');
    set_attr('HR_APR_DISPLAY_NAME_ATTR',   'HRG Roles');
    set_attr('HR_APR_SOURCE_ATTR',         '11032');
    set_attr('HR_APR_API_INSERTION_ATTR',  'N');

    ------------------------------------------------------------
    -- MISSING BLOCK C: FORWARD_TO Origin System Attrs
    ------------------------------------------------------------
    set_attr('FORWARD_TO_ORIG_SYS_ATTR',   'PQH_ROLE');
    set_attr('FORWARD_TO_ITEM_CLASS_ATTR', 'header');
    set_attr_num('FORWARD_TO_ITEM_ID_ATTR', l_transaction_id);
    set_attr('FORWARD_FROM_ORIG_SYS_ATTR', 'PER');

    ------------------------------------------------------------
    -- MISSING BLOCK D: Process Behavior Control
    ------------------------------------------------------------
    set_attr('HR_NEW_TRANSACTION',
             'TIMEOUT ^ APPROVETWICE ^ HR_TRANS_MONITOR');
    set_attr('HR_PARALLEL_ATTR',           'SERIAL');
    ---------
    set_attr_num('HR_AME_APP_ID_ATTR',     800);

    ------------------------------------------------------------
    -- MISSING BLOCK E: Mail Query placeholder
    ------------------------------------------------------------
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
    -- 14. Start Workflow
    ------------------------------------------------------------
    WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);


/*
    ------------------------------------------------------------
    -- 15. Notifications  (exactly as in commented/working version)
    ------------------------------------------------------------
    DECLARE
        l_act_id_fwd         NUMBER := 0;
        l_act_id_appr        NUMBER := 0;
        l_context_fwd        VARCHAR2(200);
        l_context_appr       VARCHAR2(200);
        l_group_nid          NUMBER;
        l_first_approver_nid NUMBER;

        CURSOR c_activities IS
            SELECT PROCESS_ACTIVITY
            FROM   wf_item_activity_statuses
            WHERE  item_type       = 'HRSSA'
            AND    item_key        = l_item_key
            AND    activity_status = 'NOTIFIED'
            ORDER BY PROCESS_ACTIVITY;
    BEGIN
        FOR a IN c_activities LOOP
            IF l_act_id_fwd = 0 THEN
                l_act_id_fwd := a.PROCESS_ACTIVITY;
            ELSE
                l_act_id_appr := a.PROCESS_ACTIVITY;
            END IF;
        END LOOP;

        IF l_act_id_appr = 0 THEN
            l_act_id_appr := l_act_id_fwd;
        END IF;
        
        l_act_id_fwd := '176980';
        l_act_id_appr := '176954';

        l_context_fwd  := 'HRSSA:' || l_item_key || ':' || l_act_id_fwd;
        l_context_appr := 'HRSSA:' || l_item_key || ':' || l_act_id_appr;

        --------------------------------------------------------
        -- 15a. Submitter FWD notification
        --------------------------------------------------------
        l_nid := WF_NOTIFICATION.SEND(
                     role     => l_username,
                     msg_type => 'HRSSA',
                     msg_name => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG'
                 );

        BEGIN
            WF_NOTIFICATION.SETATTRTEXT(
                l_nid, 'PROCESS_DISPLAY_NAME',
                'Personal Information - Dependents And Beneficiaries');
        EXCEPTION WHEN OTHERS THEN NULL;
        END;

        BEGIN
            WF_NOTIFICATION.SETATTRTEXT(
                l_nid, 'FORWARD_TO_DISPLAY_NAME', 'HRG Roles');
        EXCEPTION WHEN OTHERS THEN NULL;
        END;

        BEGIN
            WF_NOTIFICATION.SETATTRNUMBER(l_nid, 'TRANSACTION_ID', l_transaction_id);
        EXCEPTION WHEN OTHERS THEN NULL;
        END;
        
        BEGIN
            WF_NOTIFICATION.SETATTRTEXT(
                l_nid, 'WF_NOTE', '');
        EXCEPTION WHEN OTHERS THEN NULL;
        END;

        UPDATE wf_notifications
        SET    callback           = 'WF_ENGINE.CB',
               context            = l_context_fwd,
               original_recipient = l_username,
               from_user          = 'SYSADMIN',
               to_user            = l_display_name,
               from_role          = 'SYSADMIN',
               item_key           = TO_CHAR(l_item_key),
               due_date           = SYSDATE + 365,
               end_date           = NULL,
               status             = 'OPEN'
        WHERE  notification_id = l_nid;
        
        update wf_item_activity_statuses set ASSIGNED_USER=l_username, NOTIFICATION_ID=l_nid
                where item_key=l_item_key and process_activity=l_act_id_fwd;

        l_notification_id := l_nid;

        --------------------------------------------------------
        -- 15b. Approver notifications ? one per active role member
        --------------------------------------------------------
        l_first_approver_nid := NULL;
        l_group_nid          := NULL;

        FOR r IN (
            SELECT wu.name         AS wf_username,
                   wu.display_name AS display_name
            FROM   wf_user_roles  ur,
                   wf_users       wu
            WHERE  ur.role_name     = l_forward_to_role
            AND    ur.partition_id NOT IN (9, 8, 7, 6, 4)
            AND    wu.name          = ur.user_name
            AND    wu.status        = 'ACTIVE'
            ORDER BY wu.status, wu.display_name
        )
        LOOP
            l_nid := WF_NOTIFICATION.SEND(
                         role     => r.wf_username,
                         msg_type => 'HRSSA',
                         msg_name => 'HR_EMBED_RN_NTF_APPR_MSG'
                     );

            IF l_first_approver_nid IS NULL THEN
                l_first_approver_nid := l_nid;
                l_group_nid          := l_nid;
            END IF;
            
            /*
            if l_group_nid is not null then 
              l_nid := WF_NOTIFICATION.SENDGROUP(
                         role     => r.wf_username,
                         msg_type => 'HRSSA',
                         msg_name => 'HR_EMBED_RN_NTF_APPR_MSG'
                     );
             end if ;  */
            
/*
            BEGIN
                WF_NOTIFICATION.SETATTRTEXT(
                    l_nid, 'CREATOR_PERSON_DISPLAY_NAME', l_display_name);
            EXCEPTION WHEN OTHERS THEN NULL;
            END;

            BEGIN
                WF_NOTIFICATION.SETATTRNUMBER(l_nid, 'TRANSACTION_ID', l_transaction_id);
            EXCEPTION WHEN OTHERS THEN NULL;
            END;

            BEGIN
                WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FORWARD_TO_USERNAME', l_forward_to_role);
            EXCEPTION WHEN OTHERS THEN NULL;
            END;

            BEGIN
                WF_NOTIFICATION.SETATTRTEXT(l_nid, 'FROM_ROLE', l_username);
            EXCEPTION WHEN OTHERS THEN NULL;
            END;

            UPDATE wf_notifications
            SET    group_id           = l_group_nid,
                   callback           = 'WF_ENGINE.CB',
                   context            = l_context_appr,
                   original_recipient = r.wf_username,
                   from_user          = l_display_name,
                   to_user            = r.display_name,
                   from_role          = l_username,
                   item_key           = TO_CHAR(l_item_key),
                   due_date           = SYSDATE + 365,
                   end_date           = NULL,
                   status             = 'OPEN'
            WHERE  notification_id = l_nid;
            
--            update wf_item_activity_statuses set ASSIGNED_USER='PQH_ROLE:19013', NOTIFICATION_ID=l_group_nid
--                where item_key=l_item_key and process_activity=l_act_id_appr;


        END LOOP;
        
       

        
    
        

        COMMIT;
    END;
*/


    --DECLARE
    --    l_notif_id NUMBER;
    BEGIN
        DependentNotif(
            p_item_key        => l_item_key,
            p_username        => l_username,
            p_display_name    => l_username,
            p_forward_to_role => l_forward_to_role,
            p_transaction_id  => l_transaction_id,
            x_first_notif_id  => l_notification_id
        );

    --    DBMS_OUTPUT.PUT_LINE('First Notification ID: ' || l_notification_id);
    END;


/*
        
BEGIN

delete from wf_item_activity_statuses where item_key = l_item_key;

INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 43533, 'ACTIVE', NULL, NULL, NULL, SYSDATE, SYSDATE, 56);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 176916, 'COMPLETE', 'EQ', NULL, NULL, SYSDATE, SYSDATE, 23);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 176954, 'NOTIFIED', NULL, 'PQH_ROLE:19013', l_group_nid, SYSDATE, SYSDATE, 29);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 176968, 'COMPLETE', NULL, NULL, NULL, SYSDATE, SYSDATE, 27);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 176971, 'COMPLETE', NULL, NULL, NULL, SYSDATE, SYSDATE, 21);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 176980, 'COMPLETE', NULL, l_username, 24094964, SYSDATE, SYSDATE, 25);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 180783, 'ACTIVE', NULL, NULL, NULL, SYSDATE, SYSDATE, 20);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 180787, 'COMPLETE', 'APPROVAL', NULL, NULL, SYSDATE, SYSDATE, 18);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 180791, 'COMPLETE', 'N', NULL, NULL, SYSDATE, SYSDATE, 16);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 180796, 'COMPLETE', 'Y', NULL, NULL, SYSDATE, SYSDATE, 14);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 180798, 'COMPLETE', 'F', NULL, NULL, SYSDATE, SYSDATE, 12);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 180800, 'COMPLETE', NULL, NULL, NULL, SYSDATE, SYSDATE, 10);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183170, 'COMPLETE', 'RESUBMIT', NULL, NULL, SYSDATE, SYSDATE, 59);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183172, 'COMPLETE', 'HR_NEXT', NULL, NULL, SYSDATE, SYSDATE, 66);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183176, 'ACTIVE', NULL, NULL, NULL, SYSDATE, SYSDATE, 9);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183177, 'COMPLETE', 'HR_ADD_CONTACTS', NULL, NULL, SYSDATE, SYSDATE, 63);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183180, 'ACTIVE', NULL, NULL, NULL, SYSDATE, SYSDATE, 69);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183184, 'COMPLETE', 'SUCCESS', NULL, NULL, SYSDATE, SYSDATE, 61);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183188, 'COMPLETE', NULL, NULL, NULL, SYSDATE, SYSDATE, 57);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183740, 'NOTIFIED', NULL, NULL, NULL, SYSDATE, SYSDATE, 32);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183748, 'COMPLETE', 'Y', NULL, NULL, SYSDATE, SYSDATE, 2);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183756, 'COMPLETE', 'NEXT', NULL, NULL, SYSDATE, SYSDATE, 7);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183764, 'COMPLETE', 'NEXT', NULL, NULL, SYSDATE, SYSDATE, 4);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183768, 'COMPLETE', 'HR_NEXT', NULL, NULL, SYSDATE, SYSDATE, 74);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183776, 'COMPLETE', 'NEXT', NULL, NULL, SYSDATE, SYSDATE, 77);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183778, 'COMPLETE', 'HR_ADD_UPD_CONTACT', NULL, NULL, SYSDATE, SYSDATE, 72);
INSERT INTO wf_item_activity_statuses (ITEM_TYPE, ITEM_KEY, PROCESS_ACTIVITY, ACTIVITY_STATUS, ACTIVITY_RESULT_CODE, ASSIGNED_USER, NOTIFICATION_ID, BEGIN_DATE, END_DATE, EXECUTION_TIME) VALUES ('HRSSA', l_item_key, 183788, 'COMPLETE', NULL, NULL, NULL, SYSDATE, SYSDATE, 70);

COMMIT;

END;

*/


    ------------------------------------------------------------
    -- 16. Return
    ------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT l_transaction_id  AS transaction_id,
               l_item_key        AS item_key,
               l_notification_id AS notification_id,
               'SUCCESS'         AS status,
               'Dependent request submitted successfully' AS message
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
END AddDependent;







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
    select * from (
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

    -- ? Requestor (derived ONCE)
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

        -- ? SAME for all rows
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

    -- ? Join requestor ONCE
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
    ) where action_status !='Submit'
    ORDER BY NOTIFICATION_ID;


EXCEPTION
    WHEN OTHERS THEN
        x_return_status := 'U';
        x_msg_data      := 'Unexpected error in GetApproverDetails: ' || SQLERRM;
        IF p_recordset%ISOPEN THEN
            CLOSE p_recordset;
        END IF;
END GetApproverDetails;




PROCEDURE ActionPendingRequests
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



-------
begin
SELECT assigned_user
INTO   l_assigned_user
FROM   wf_item_activity_statuses
WHERE  item_key        = l_item_key
AND    process_activity = 176954;
end;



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

DBMS_OUTPUT.PUT_LINE('notifiaction id : ' || p_notification_id);
DBMS_OUTPUT.PUT_LINE('recipient role: ' || l_recipient_role);
DBMS_OUTPUT.PUT_LINE('recipient role: ' || l_item_key);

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



IF l_assigned_user = 'PQH_ROLE:19013' THEN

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
            RETURN;
    END;

    BEGIN
        DependentNotif(
            p_item_key        => l_item_key,
            p_username        => l_recipient_role,
            p_display_name    => l_recipient_role,
            p_forward_to_role => 'PQH_ROLE:31013',
            p_transaction_id  => l_transaction_id,
            x_first_notif_id  => l_notification_id
        );
        --DBMS_OUTPUT.PUT_LINE('First Notification ID: ' || l_notification_id);
    END;


end if ;

IF l_assigned_user = 'PQH_ROLE:31013' THEN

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
            RETURN;
    END;

    -- Resolve transaction_step_id into a variable first
    BEGIN
        SELECT transaction_step_id
        INTO   l_step_id
        FROM   hr_api_transaction_steps
        WHERE  transaction_id = l_transaction_id
        AND    ROWNUM         = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            DBMS_OUTPUT.PUT_LINE('No step found for transaction_id: ' || l_transaction_id);
            RETURN;
    END;




-----------------
DECLARE
    l_action             VARCHAR2(50);
    l_contact_person_id  NUMBER;
    l_first_name         VARCHAR2(150);
    l_last_name          VARCHAR2(150);
    l_sex                VARCHAR2(10);
    l_date_of_birth      DATE;
    l_national_id        VARCHAR2(100);
    l_title              VARCHAR2(50);
    l_start_date         DATE;
    l_contact_type       VARCHAR2(50);
    l_cid_expiry_date    DATE;

BEGIN
    ------------------------------------------------------------
    -- 1. Pick action
    ------------------------------------------------------------
    SELECT varchar2_value
    INTO   l_action
    FROM   hr_api_transaction_values
    WHERE  transaction_step_id = l_step_id
    AND    name                = 'P_ACTION';

    ------------------------------------------------------------
    -- 2. UPDATE
    ------------------------------------------------------------
    IF l_action = 'UPDATE' THEN

        SELECT MAX(CASE name WHEN 'P_CONTACT_PERSON_ID'  THEN number_value   END),
               MAX(CASE name WHEN 'P_FIRST_NAME'         THEN varchar2_value END),
               MAX(CASE name WHEN 'P_LAST_NAME'          THEN varchar2_value END),
               MAX(CASE name WHEN 'P_SEX'                THEN varchar2_value END),
               MAX(CASE name WHEN 'P_DATE_OF_BIRTH'      THEN date_value     END),
               MAX(CASE name WHEN 'P_NATIONAL_IDENTIFIER' THEN varchar2_value END),
               MAX(CASE name WHEN 'P_TITLE'              THEN varchar2_value END),
               MAX(CASE name WHEN 'P_START_DATE'         THEN date_value     END),
               MAX(CASE name WHEN 'P_CONTACT_TYPE'       THEN varchar2_value END),
               MAX(CASE name WHEN 'P_CID_EXPIRY_DATE'    THEN date_value     END)
        INTO   l_contact_person_id,
               l_first_name,
               l_last_name,
               l_sex,
               l_date_of_birth,
               l_national_id,
               l_title,
               l_start_date,
               l_contact_type,
               l_cid_expiry_date
        FROM   hr_api_transaction_values
        WHERE  transaction_step_id = l_step_id;

        -- Update person record
        UPDATE per_all_people_f
        SET    first_name                       = NVL(l_first_name,         first_name),
               last_name                        = NVL(l_last_name,          last_name),
               full_name                        = NVL(l_first_name,         first_name) ||' '||NVL(l_last_name,          last_name),
               sex                              = NVL(l_sex,                sex),
               date_of_birth                    = NVL(l_date_of_birth,      date_of_birth),
               national_identifier              = NVL(l_national_id,        national_identifier),
               title                            = NVL(l_title,              title),
               per_information1                 = NVL(l_cid_expiry_date,    per_information1),   -- adjust DFF column if different
               last_update_date                 = SYSDATE,
               last_updated_by                  = l_user_id
        WHERE  person_id                        = l_contact_person_id
        AND    effective_end_date               = TO_DATE('31/12/4712','DD/MM/YYYY');  -- current row only

        -- Update relationship record
        UPDATE per_contact_relationships
        SET    contact_type                     = NVL(l_contact_type,       contact_type),
               date_start                       = NVL(l_start_date,         date_start),
               last_update_date                 = SYSDATE,
               last_updated_by                  = l_user_id
        WHERE  contact_person_id                = l_contact_person_id;

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('UPDATE completed for contact_person_id: ' || l_contact_person_id);

    ------------------------------------------------------------
    -- 3. DELETE
    ------------------------------------------------------------
    ELSIF l_action = 'DELETE' THEN

        SELECT MAX(CASE name WHEN 'P_CONTACT_PERSON_ID' THEN number_value END)
        INTO   l_contact_person_id
        FROM   hr_api_transaction_values
        WHERE  transaction_step_id = l_step_id;

        -- Delete relationship first (FK child), then person record
        DELETE FROM per_contact_relationships
        WHERE  contact_person_id = l_contact_person_id;

        DELETE FROM per_all_people_f
        WHERE  person_id = l_contact_person_id;

        COMMIT;
        DBMS_OUTPUT.PUT_LINE('DELETE completed for contact_person_id: ' || l_contact_person_id);

    ------------------------------------------------------------
    -- 4. INSERT
    ------------------------------------------------------------
    ELSIF l_action = 'INSERT' THEN

        BEGIN
            HR_PROCESS_CONTACT_SS.PROCESS_CREATE_CONTACT_API(
                p_validate            => FALSE,
                p_transaction_step_id => l_step_id,
                p_effective_date      => TRUNC(SYSDATE)   -- use SYSDATE; avoid hardcoded date
            );
            COMMIT;
            DBMS_OUTPUT.PUT_LINE('INSERT completed for step_id: ' || l_step_id);
        EXCEPTION
            WHEN OTHERS THEN
                ROLLBACK;
                DBMS_OUTPUT.PUT_LINE('INSERT Error: ' || SQLERRM);
                RAISE;
        END;

    ------------------------------------------------------------
    -- 5. Unknown action
    ------------------------------------------------------------
    ELSE
        DBMS_OUTPUT.PUT_LINE('Unknown action: ' || l_action || ' ? no operation performed.');

    END IF;

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('DECLARE block Error: ' || SQLERRM);
        RAISE;
END;

----------



END IF;




   OPEN p_recordset FOR
      SELECT x_msg_data as message, l_transaction_id as transaction_id, p_notification_id as notification_id FROM dual;

EXCEPTION
   WHEN OTHERS THEN
      x_return_status := 'E';
      x_msg_data      := 'Error: ' || SQLERRM;

      OPEN p_recordset FOR
         SELECT x_msg_data AS message FROM dual;
END ActionPendingRequests;


/*

PROCEDURE UpdateDependent (
    p_emp_num         IN VARCHAR2 DEFAULT NULL,
    p_email           IN VARCHAR2 DEFAULT NULL,
    p_username        IN VARCHAR2 DEFAULT NULL,
    p_dependent_id    IN NUMBER,   -- MANDATORY
    x_return_status   OUT VARCHAR2,
    x_msg_data        OUT VARCHAR2,
    p_recordset       OUT SYS_REFCURSOR,
    p_first_name      IN VARCHAR2 DEFAULT NULL,
    p_last_name       IN VARCHAR2 DEFAULT NULL,
    p_gender          IN VARCHAR2 DEFAULT NULL,
    p_date_of_birth   IN DATE DEFAULT NULL,
    p_relationship    IN VARCHAR2 DEFAULT NULL,
    p_start_date      IN DATE DEFAULT NULL,
    p_civil_id        IN VARCHAR2 DEFAULT NULL,
    p_cid_expiry_date IN DATE DEFAULT NULL,
    p_title           IN VARCHAR2 DEFAULT NULL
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

    -- Existing values
    l_old_first_name     VARCHAR2(150);
    l_old_last_name      VARCHAR2(150);
    l_old_gender         VARCHAR2(30);
    l_old_dob            DATE;
    l_old_relationship   VARCHAR2(100);
    l_old_start_date     DATE;
    l_old_civil_id       VARCHAR2(100);

    -- Notification
    l_forward_to_role VARCHAR2(320) := 'PQH_ROLE:19013';
    l_nid NUMBER;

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

    ------------------------------------------------------------
    -- 1. Validate dependent_id
    ------------------------------------------------------------
    IF p_dependent_id IS NULL THEN
        x_msg_data := 'Dependent ID is mandatory';
        RETURN;
    END IF;



----- get username -------

    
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
    -- 2. Fetch Employee Context
    ------------------------------------------------------------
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
    AND    paaf.primary_flag = 'Y';

    ------------------------------------------------------------
    -- 3. Fetch Existing Dependent Data
    ------------------------------------------------------------
    ------------------------------------------------------------
-- 3. Fetch Existing Dependent Data (via PER_ALL_PEOPLE_F)
------------------------------------------------------------
BEGIN
    SELECT papf.first_name,
           papf.last_name,
           papf.sex,
           papf.date_of_birth,
           pcr.CONTACT_TYPE,
           pcr.date_start,
           papf.national_identifier
    INTO   l_old_first_name,
           l_old_last_name,
           l_old_gender,
           l_old_dob,
           l_old_relationship,
           l_old_start_date,
           l_old_civil_id
    FROM   per_contact_relationships pcr,
           per_all_people_f          papf
    WHERE  pcr.contact_person_id = papf.person_id
    AND    pcr.contact_relationship_id = p_dependent_id
    AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
    AND    SYSDATE BETWEEN NVL(pcr.date_start, SYSDATE - 1)
                       AND NVL(pcr.date_end,   SYSDATE + 1);

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        x_msg_data := 'Dependent not found for dependent_id: ' || p_dependent_id;
        RETURN;
END;


    ------------------------------------------------------------
    -- 4. Generate Item Key
    ------------------------------------------------------------
    SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL
    INTO   l_item_key FROM dual;

    ------------------------------------------------------------
    -- 5. Build XML (OLD + NEW values staged)
    ------------------------------------------------------------
    l_xml_data :=
    '<TRANSACTION>'                                                         ||
      '<PERSON_ID>'     || l_person_id     || '</PERSON_ID>'                ||
      '<ASSIGNMENT_ID>' || l_assignment_id || '</ASSIGNMENT_ID>'            ||
      '<DEPENDENT>'                                                          ||
        '<TITLE>'        || NVL(p_title, '')                                || '</TITLE>'       ||  -- NEW
        '<FIRST_NAME>'   || p_first_name                                    || '</FIRST_NAME>'  ||
        '<LAST_NAME>'    || p_last_name                                     || '</LAST_NAME>'   ||
        '<GENDER>'       || p_gender                                        || '</GENDER>'      ||
        '<DOB>'          || TO_CHAR(p_date_of_birth, 'YYYY-MM-DD')          || '</DOB>'         ||
        '<RELATIONSHIP>' || p_relationship                                  || '</RELATIONSHIP>'||
        '<START_DATE>'   || TO_CHAR(p_start_date, 'YYYY-MM-DD')             || '</START_DATE>'  ||
        '<CIVIL_ID>'     || NVL(p_civil_id, '')                             || '</CIVIL_ID>'    ||
        '<CID_EXPIRY_DATE>' || NVL(TO_CHAR(p_cid_expiry_date, 'YYYY-MM-DD'), '') || '</CID_EXPIRY_DATE>' || -- NEW
      '</DEPENDENT>'                                                         ||
    '</TRANSACTION>';


    ------------------------------------------------------------
    -- 6. Insert Transaction
    ------------------------------------------------------------
    INSERT INTO hr_api_transactions (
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
        TRANSACTION_PRIVILEGE
    )
    VALUES (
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
        'DPDNT_UPDATE',
        'Dependents Update',
        'PRIVATE'
    )
    RETURNING transaction_id INTO l_transaction_id;

    COMMIT;

    ------------------------------------------------------------
    -- 7. Create & Start Workflow
    ------------------------------------------------------------
    WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');

    set_attr_num('TRANSACTION_ID', l_transaction_id);
    set_attr('HR_PERINFO_ACTION_TYPE', 'UPDATE');

    WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);

    ------------------------------------------------------------
    -- 8. Get Activity ID for Context
    ------------------------------------------------------------
    DECLARE
        l_act_id NUMBER;
        l_context VARCHAR2(200);
    BEGIN
        SELECT notification_id
        INTO   l_act_id
        FROM   wf_item_activity_statuses
        WHERE  item_type='HRSSA'
        AND    item_key=l_item_key
        AND    activity_status='NOTIFIED'
        AND    ROWNUM=1;

        l_context := 'HRSSA:'||l_item_key||':'||l_act_id;

        --------------------------------------------------------
        -- 9. Send Notification
        --------------------------------------------------------
        l_nid := WF_NOTIFICATION.SEND(
                    role     => l_username,
                    msg_type => 'HRSSA',
                    msg_name => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG');

        UPDATE wf_notifications
        SET context = l_context,
            status  = 'OPEN'
        WHERE notification_id = l_nid;

        l_notification_id := l_nid;

        COMMIT;
    END;

    ------------------------------------------------------------
    -- 10. Return Output
    ------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT l_transaction_id transaction_id,
               l_item_key item_key,
               l_notification_id notification_id,
               'SUCCESS' status,
               'Dependent update submitted' message
        FROM dual;

    x_return_status := 'S';
    x_msg_data := 'SUCCESS';

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        x_return_status := 'E';
        x_msg_data := SQLERRM;
        OPEN p_recordset FOR
            SELECT x_msg_data FROM dual;
END UpdateDependent;

*/







PROCEDURE DeleteDependent (
    p_emp_num         IN VARCHAR2 DEFAULT NULL,
    p_email           IN VARCHAR2 DEFAULT NULL,
    p_username        IN VARCHAR2 DEFAULT NULL,
    p_dependent_id    IN NUMBER,                 -- dependent's person_id (REQUIRED)
    p_document_id     IN  NUMBER,
    x_return_status   OUT VARCHAR2,
    x_msg_data        OUT VARCHAR2,
    p_recordset       OUT SYS_REFCURSOR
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
    -- 9. Transaction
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
        'Dependents And Beneficiaries',
        1003065,
        'HR_API_TRANSACTIONS',
        l_transaction_id,
        'DELETE',                   -- DELETE transaction type
        16409, 'DPDNT_DEL_CONT', 33075, SYSDATE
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
        'HR_PROCESS_CONTACT_SS.PROCESS_DELETE_CONTACT_API',  -- DELETE API name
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
    insert_value('P_ACTION', 'VARCHAR2', 'DELETE', NULL, NULL);  -- DELETE action

    -- Flags
    insert_value('P_BONDHOLDER_FLAG',            'VARCHAR2', 'N', NULL, NULL);
    insert_value('P_CREATE_MIRROR_FLAG',          'VARCHAR2', 'Y', NULL, NULL);
    insert_value('P_RLTD_PER_RSDS_W_DSGNTR_FLAG','VARCHAR2', 'Y', NULL, NULL);

    -- Date
    insert_value('P_DATE_START', 'DATE', NULL, NULL, TO_DATE('09-APR-2020','DD-MON-YYYY'));

    -- Timestamp stored as VARCHAR2
    insert_value('P_MIRROR_CONT_ATTRIBUTE1', 'VARCHAR2', '2028/04/06 00:00:00', NULL, NULL);

    -- Type
    insert_value('P_MIRROR_TYPE', 'VARCHAR2', 'P', NULL, NULL);

    -- Number
    insert_value('P_REVIEW_ACTID', 'NUMBER', NULL, 183768, NULL);

    -- Core identifiers
    insert_value('P_PERSON_ID',         'NUMBER',   NULL, l_person_id,         NULL);
    insert_value('P_BUSINESS_GROUP_ID', 'NUMBER',   NULL, l_business_group_id, NULL);
    insert_value('P_ASSIGNMENT_ID',     'NUMBER',   NULL, l_assignment_id,     NULL);
    insert_value('P_ITEM_KEY',          'VARCHAR2', l_item_key, NULL,           NULL);
    insert_value('P_ITEM_TYPE',         'VARCHAR2', 'HRSSA',    NULL,           NULL);

    -- DELETE operation and section name
    insert_value('P_CONTACT_OPERATION',    'VARCHAR2', 'DPDNT_DEL_CONT',  NULL, NULL);
    insert_value('P_PROCESS_SECTION_NAME', 'VARCHAR2', 'DELETE_CONTACT',  NULL, NULL);
    insert_value('P_REVIEW_PROC_CALL',     'VARCHAR2', 'HrContacts',      NULL, NULL);

    -- The dependent's own person_id so the API knows which record to delete
    insert_value('P_CONTACT_PERSON_ID', 'NUMBER', NULL, p_dependent_id, NULL);

    -- Audit linkage
    insert_value('P_LOGIN_PERSON_ID', 'NUMBER', NULL, l_person_id,   NULL);
    insert_value('P_PERSON_TYPE_ID',  'NUMBER', NULL, 49,            NULL);
    insert_value('P_ACTIVITY_ID',     'NUMBER', NULL, l_activity_id, NULL);
    insert_value('P_REVIEW_ACTID',    'NUMBER', NULL, l_activity_id, NULL);
    
    insert_value('P_DOCUMENT_ID',          'VARCHAR2', p_document_id, NULL,           NULL);
    insert_value('P_WORKFLOW_TYPE',        'VARCHAR2', 'Delete Dependent',    NULL,           NULL);

    ------------------------------------------------------------
    -- 12. Create Workflow Process
    ------------------------------------------------------------
    WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');

    ------------------------------------------------------------
    -- 13. Set Workflow Attributes
    ------------------------------------------------------------

    set_attr('APPROVAL_CREATOR_DISPLAY_NAME',   'Ahmed Ellotf');
    set_attr('APPROVAL_CREATOR_USERNAME',        'AHAMDY');

    set_attr('APPROVAL_GENERIC_URL',
        'JSP:/OA_HTML/OA.jsp?akRegionCode=HR_REVIEW_TOP_SS' ||
        '&akRegionApplicationId=800&NtfId=-&#NID-' ||
        '&retainAM=Y&OAFunc=HR_PERINFO_SS');

    set_attr('COMMON_ATTRIBUTE_FOR_MESSAGES',    'OA.jsp');
    set_attr('IMG_VIEW_ACTION',                  '/OA_HTML/');
    set_attr('OTA_SKIP_REVIEW_PAGE',             'NO');

    set_attr('USER_NAME',                        'AHAMDY');
    set_attr('CREATOR_PERSON_USERNAME',          'AHAMDY');
    set_attr('CURRENT_PERSON_USERNAME',          'AHAMDY');
    set_attr('CREATOR_PERSON_DISPLAY_NAME',      'Ahmed Ellotf');
    set_attr('CURRENT_PERSON_DISPLAY_NAME',      'Ahmed Ellotf');

    set_attr('FORWARD_FROM_USERNAME',            'AHAMDY');
    set_attr('FORWARD_FROM_DISPLAY_NAME',        'Ahmed Ellotf');

    set_attr('FORWARD_TO_USERNAME',              'PQH_ROLE:19013');
    set_attr('FORWARD_TO_DISPLAY_NAME',          'HRG Roles');
    set_attr('FORWARD_TO_USER',                  'to HRG Roles');

    set_attr('HR_AME_APP_ID_ATTR',               '800');
    set_attr('HR_AME_TRAN_TYPE_ATTR',            'SSHRMS');
    set_attr('HR_RUNTIME_APPROVAL_REQ_FLAG',     'YES_DYNAMIC');
    set_attr('HR_APPROVAL_PRC_VERSION',          'V5');
    set_attr('HR_APR_NAME_ATTR',                 'PQH_ROLE:19013');

    set_attr('HR_APPR_LIST_CLEAR_ON_REJECT',     'Y');
    set_attr('HR_APPR_NTF_ON_REJ_REQD',          'N');
    set_attr('HR_BLOCK_ATTR',                    'Y');

    set_attr('ON_SUBMIT_NTF_MSG_ATTR',   'HR_EMBED_NTF_ONSUBMIT_FWD_MSG1');
    set_attr('ON_APPROVAL_NTF_MSG_ATTR', 'HR_NOTIFY_ONAPPR_FWD_MSG1');
    set_attr('FYI_NTF_DETAILS',          'Y');
    set_attr('HR_REVIEW_TEMPLATE_RN_ATTR',       'HR_REVIEWRN_NTF');

    set_attr('PROCESS_NAME',             'HR_PERSONAL_INFO_JSP_PRC');
    set_attr('PROCESS_DISPLAY_NAME',
        'Personal Information - Dependents And Beneficiaries');
    set_attr('PROCESS_ORDER_STRING',
        '%183177%1%183172%2%183768%3%183776%4%183764%5%');
    set_attr_num('HR_FIRST_ACTIVITY_ID', 183177);
    set_attr('HR_TRANS_PROCESS_DISPLAY_NAME',
        'plsql:hr_workflow_ss.getProcessDisplayName/&#NID');
    set_attr('PRC_MULTIPLE_FOR_APPROVALS',       'IGNORE');
    set_attr('PERFORMER',                        'SYSADMIN');
    set_attr('ENROLL_IN_CLASS_APPROVAL_MODE',    'SELF_BOOKING');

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

    set_attr('HR_PERZ_LOCALIZATION_CODE_ATTR',   'KW');
    set_attr('HR_PERZ_ORGANIZATION_ID_ATTR',     '21');

    set_attr('HR_SECTION_DISPLAY_NAME',          'Dependents And Beneficiaries');
    set_attr('HR_REVIEW_HEADER_STYLE',           'PER_HEADER');
    set_attr('HR_PERINFO_PROCESS_SECTION',       'CONTACTS');
    set_attr('HR_PERINFO_ACTION_TYPE',           'DELETE');          -- DELETE action type
    set_attr('HR_SELECTED_PERSON_TYPE_ATTR',     'E');

    set_attr('TRANSACTION_PRIVILEGE',            'PRIVATE');
    set_attr('HR_RESTRICT_EDIT_ATTR',            'N');
    set_attr('HR_RESTRICT_RFC_ATTR',             'N');
    set_attr('HR_CUSTOM_RETURN_FOR_CORR',        'N');
    set_attr('HR_TERM_SUP_FLAG',                 'N');

    set_attr('SAVE_ATTACHMENT',                  'Y');
    set_attr('SAVE_FOR_LATER',                   'N');
    set_attr('HR_SALARY_BASIS_CHANGE_TOKEN',     'Salary Basis Change');
    set_attr('HR_CCMGR_COST_CENTER_LIST',
        'plsqlclob:hr_ccmgr_ss.get_noaccess_list/&CURRENT_PERSON_ID');
    set_attr('HR_DEPT_EMAIL',                    'TEC2579KQ');

    set_attr('TRAN_SUBMIT',                      'Y');

    set_attr('P_CALLED_FROM',                    'HR_PERINFO_SS');
    set_attr('P_EFFECTIVE_DATE',                 '2026-04-26');
    set_attr('P_ASSIGNMENT_ID',                  '16409');

    set_attr('HR_NTF_ATTACHMENTS_ATTR',
        'FND:entity=PQH_SS_ATTACHMENT&pk1name=TransactionId&pk1value='
        || TO_CHAR(l_transaction_id));

    set_attr('HR_ADDITIONAL_JSP_PARAMS_ATTR',
        '&pPersonId=33075' ||
        '&pProcessName=HR_PERSONAL_INFO_JSP_PRC' ||
        '&pItemType=HRSSA&pCalledFrom=HR_PERINFO_SS&pEffectiveDate=');

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('All attributes set successfully for: ' || l_item_key);

    -- MISSING BLOCK A
    set_attr_num('TRANSACTION_ID',        l_transaction_id);
    set_attr_num('CURRENT_PERSON_ID',     l_person_id);
    set_attr_num('CURRENT_ASSIGNMENT_ID', l_assignment_id);

    -- MISSING BLOCK B
    set_attr('HR_APR_ORIG_SYSTEM_ATTR',   'PQH_ROLE');
    set_attr('HR_APR_ITEM_CLASS_ATTR',    'header');
    set_attr_num('HR_APR_ITEM_ID_ATTR',   l_transaction_id);
    set_attr('HR_APR_AUTHORITY_ATTR',     'Y');
    set_attr('HR_APR_CATEGORY_ATTR',      'A');
    set_attr('HR_APR_DISPLAY_NAME_ATTR',  'HRG Roles');
    set_attr('HR_APR_SOURCE_ATTR',        '11032');
    set_attr('HR_APR_API_INSERTION_ATTR', 'N');

    -- MISSING BLOCK C
    set_attr('FORWARD_TO_ORIG_SYS_ATTR',   'PQH_ROLE');
    set_attr('FORWARD_TO_ITEM_CLASS_ATTR', 'header');
    set_attr_num('FORWARD_TO_ITEM_ID_ATTR', l_transaction_id);
    set_attr('FORWARD_FROM_ORIG_SYS_ATTR', 'PER');

    -- MISSING BLOCK D
    set_attr('HR_NEW_TRANSACTION',
             'TIMEOUT ^ APPROVETWICE ^ HR_TRANS_MONITOR');
    set_attr('HR_PARALLEL_ATTR',           'SERIAL');
    set_attr_num('HR_AME_APP_ID_ATTR',     800);

    -- MISSING BLOCK E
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
    -- 14. Start Workflow
    ------------------------------------------------------------
    WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);

    ------------------------------------------------------------
    -- 15. Notifications
    ------------------------------------------------------------
    BEGIN
        DependentNotif(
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
               'Dependent delete request submitted successfully' AS message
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
END DeleteDependent;







/*

PROCEDURE DeleteDependent (
    p_emp_num         IN VARCHAR2 DEFAULT NULL,
    p_email           IN VARCHAR2 DEFAULT NULL,
    p_username        IN VARCHAR2 DEFAULT NULL,
    p_dependent_id    IN NUMBER,   -- MANDATORY
    x_return_status   OUT VARCHAR2,
    x_msg_data        OUT VARCHAR2,
    p_recordset       OUT SYS_REFCURSOR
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

    -- Existing values
    l_old_first_name     VARCHAR2(150);
    l_old_last_name      VARCHAR2(150);
    l_old_gender         VARCHAR2(30);
    l_old_dob            DATE;
    l_old_relationship   VARCHAR2(100);
    l_old_start_date     DATE;
    l_old_civil_id       VARCHAR2(100);

    -- Notification
    l_nid NUMBER;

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

BEGIN
    x_return_status := 'E';

    ------------------------------------------------------------
    -- 1. Validate dependent_id
    ------------------------------------------------------------
    IF p_dependent_id IS NULL THEN
        x_msg_data := 'Dependent ID is mandatory';
        RETURN;
    END IF;

    l_username := UPPER(NVL(p_username, fnd_global.user_name));

    ------------------------------------------------------------
    -- 2. Fetch Employee Context
    ------------------------------------------------------------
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
    AND    paaf.primary_flag = 'Y';

    ------------------------------------------------------------
    -- 3. Fetch Existing Dependent Data
    ------------------------------------------------------------
    BEGIN
        SELECT papf.first_name,
               papf.last_name,
               papf.sex,
               papf.date_of_birth,
               pcr.contact_type,
               pcr.date_start,
               papf.national_identifier
        INTO   l_old_first_name,
               l_old_last_name,
               l_old_gender,
               l_old_dob,
               l_old_relationship,
               l_old_start_date,
               l_old_civil_id
        FROM   per_contact_relationships pcr,
               per_all_people_f papf
        WHERE  pcr.contact_person_id = papf.person_id
        AND    pcr.contact_relationship_id = p_dependent_id
        AND    SYSDATE BETWEEN papf.effective_start_date AND papf.effective_end_date
        AND    SYSDATE BETWEEN NVL(pcr.date_start, SYSDATE - 1)
                           AND NVL(pcr.date_end,   SYSDATE + 1);

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'Dependent not found for dependent_id: ' || p_dependent_id;
            RETURN;
    END;

    ------------------------------------------------------------
    -- 4. Generate Item Key
    ------------------------------------------------------------
    SELECT HR_WORKFLOW_ITEM_KEY_S.NEXTVAL
    INTO   l_item_key FROM dual;

    ------------------------------------------------------------
    -- 5. Build XML (ONLY OLD VALUES)
    ------------------------------------------------------------
    l_xml_data :=
        '<TRANSACTION>'||
          '<ACTION>DELETE</ACTION>'||
          '<DEPENDENT_ID>'||p_dependent_id||'</DEPENDENT_ID>'||

          '<OLD>'||
            '<FIRST_NAME>'||l_old_first_name||'</FIRST_NAME>'||
            '<LAST_NAME>'||l_old_last_name||'</LAST_NAME>'||
            '<GENDER>'||l_old_gender||'</GENDER>'||
            '<DOB>'||TO_CHAR(l_old_dob,'YYYY-MM-DD')||'</DOB>'||
            '<RELATIONSHIP>'||l_old_relationship||'</RELATIONSHIP>'||
            '<START_DATE>'||TO_CHAR(l_old_start_date,'YYYY-MM-DD')||'</START_DATE>'||
            '<CIVIL_ID>'||l_old_civil_id||'</CIVIL_ID>'||
          '</OLD>'||

        '</TRANSACTION>';

    ------------------------------------------------------------
    -- 6. Insert Transaction
    ------------------------------------------------------------
    INSERT INTO hr_api_transactions (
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
        transaction_privilege
    )
    VALUES (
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
        'DPDNT_DELETE',
        'Dependents Delete',
        'PRIVATE'
    )
    RETURNING transaction_id INTO l_transaction_id;

    COMMIT;

    ------------------------------------------------------------
    -- 7. Create & Start Workflow
    ------------------------------------------------------------
    WF_ENGINE.CREATEPROCESS('HRSSA', l_item_key, 'HR_PERSONAL_INFO_JSP_PRC');

    set_attr_num('TRANSACTION_ID', l_transaction_id);
    set_attr('HR_PERINFO_ACTION_TYPE', 'DELETE');

    WF_ENGINE.STARTPROCESS('HRSSA', l_item_key);

    ------------------------------------------------------------
    -- 8. Notification Context Fix
    ------------------------------------------------------------
    DECLARE
        l_act_id NUMBER;
        l_context VARCHAR2(200);
    BEGIN
        SELECT notification_id
        INTO   l_act_id
        FROM   wf_item_activity_statuses
        WHERE  item_type='HRSSA'
        AND    item_key=l_item_key
        AND    activity_status='NOTIFIED'
        AND    ROWNUM=1;

        l_context := 'HRSSA:'||l_item_key||':'||l_act_id;

        l_nid := WF_NOTIFICATION.SEND(
                    role     => l_username,
                    msg_type => 'HRSSA',
                    msg_name => 'HR_EMBD_NTFY_APPROVAL_FWD_MSG');

        UPDATE wf_notifications
        SET context = l_context,
            status  = 'OPEN'
        WHERE notification_id = l_nid;

        l_notification_id := l_nid;

        COMMIT;
    END;

    ------------------------------------------------------------
    -- 9. Return Output
    ------------------------------------------------------------
    OPEN p_recordset FOR
        SELECT l_transaction_id transaction_id,
               l_item_key item_key,
               l_notification_id notification_id,
               'SUCCESS' status,
               'Dependent delete submitted' message
        FROM dual;

    x_return_status := 'S';
    x_msg_data := 'SUCCESS';

EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        x_return_status := 'E';
        x_msg_data := SQLERRM;
        OPEN p_recordset FOR
            SELECT x_msg_data FROM dual;
END DeleteDependent;


*/


PROCEDURE UpdateEmpImg (
    p_emp_num        IN  VARCHAR2,
    p_email          IN  VARCHAR2,
    p_username       IN  VARCHAR2,
    p_img            IN  BLOB,
    x_return_status  OUT VARCHAR2,
    x_msg_data       OUT VARCHAR2,
    p_recordset      OUT SYS_REFCURSOR
)
AS
    lc_proc          CONSTANT VARCHAR2(60)  := 'UpdateEmpImg';
    lc_table_name    CONSTANT VARCHAR2(30)  := 'PER_ALL_PEOPLE_F';
    lc_program_name  CONSTANT VARCHAR2(30)  := 'PERWSIMG';

    lc_success       CONSTANT VARCHAR2(1)   := 'S';
    lc_error         CONSTANT VARCHAR2(1)   := 'E';

    l_person_id      NUMBER;
    l_employee_num   VARCHAR2(100);
    l_full_name      VARCHAR2(500);
    l_image_id       NUMBER;
    l_file_id        NUMBER;
    l_access_id      NUMBER;
    l_transfer_ret   NUMBER;
    l_transfer_msg   VARCHAR2(2000);
    l_blob_len       NUMBER;
    l_action         VARCHAR2(10);

    -- Exceptions
    ex_no_identifier    EXCEPTION;
    ex_no_image         EXCEPTION;
    ex_person_not_found EXCEPTION;
    ex_transfer_failed  EXCEPTION;

BEGIN
    x_return_status := lc_success;
    x_msg_data      := NULL;

    ------------------------------------------------------------------------
    -- VALIDATION 1: Identifier check
    ------------------------------------------------------------------------
    IF NVL(TRIM(p_emp_num), 'X') = 'X'
       AND NVL(TRIM(p_email), 'X') = 'X'
       AND NVL(TRIM(p_username), 'X') = 'X'
    THEN
        RAISE ex_no_identifier;
    END IF;

    ------------------------------------------------------------------------
    -- VALIDATION 2: Image check
    ------------------------------------------------------------------------
    IF p_img IS NULL OR DBMS_LOB.GETLENGTH(p_img) = 0 THEN
        RAISE ex_no_image;
    END IF;

    l_blob_len := DBMS_LOB.GETLENGTH(p_img);

    ------------------------------------------------------------------------
    -- PERSON RESOLUTION (SIMPLE & TOLERANT)
    ------------------------------------------------------------------------
    BEGIN
        IF p_emp_num IS NOT NULL THEN
            SELECT person_id, employee_number, full_name
            INTO   l_person_id, l_employee_num, l_full_name
            FROM   per_all_people_f
            WHERE  employee_number = TRIM(p_emp_num)
            AND    TRUNC(SYSDATE) BETWEEN effective_start_date AND effective_end_date
            FETCH FIRST 1 ROWS ONLY;

        ELSIF p_username IS NOT NULL THEN
            SELECT papf.person_id, papf.employee_number, papf.full_name
            INTO   l_person_id, l_employee_num, l_full_name
            FROM   fnd_user fu,
                   per_all_people_f papf
            WHERE  UPPER(fu.user_name) = UPPER(TRIM(p_username))
            AND    fu.employee_id = papf.person_id
            AND    TRUNC(SYSDATE) BETWEEN papf.effective_start_date AND papf.effective_end_date
            FETCH FIRST 1 ROWS ONLY;

        ELSIF p_email IS NOT NULL THEN
            SELECT person_id, employee_number, full_name
            INTO   l_person_id, l_employee_num, l_full_name
            FROM   per_all_people_f
            WHERE  UPPER(email_address) = UPPER(TRIM(p_email))
            AND    TRUNC(SYSDATE) BETWEEN effective_start_date AND effective_end_date
            FETCH FIRST 1 ROWS ONLY;
        END IF;

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE ex_person_not_found;
    END;

    ------------------------------------------------------------------------
    -- STAGE INTO FND_LOBS
    ------------------------------------------------------------------------
    SELECT fnd_lobs_s.NEXTVAL
    INTO   l_file_id
    FROM   dual;

    INSERT INTO fnd_lobs (
        file_id,
        file_name,
        file_content_type,
        file_data,
        upload_date,
        expiration_date,
        program_name,
        program_tag,
        language,
        file_format
    ) VALUES (
        l_file_id,
        'profile_' || l_employee_num || '.jpg',
        'image/jpeg',
        p_img,
        SYSDATE,
        SYSDATE + 1,
        lc_program_name,
        TO_CHAR(l_person_id),
        USERENV('LANG'),
        'binary'
    );

    l_access_id := fnd_gfm.authorize(l_file_id);

    UPDATE fnd_lob_access
    SET    file_id = l_file_id
    WHERE  access_id = l_access_id;

    ------------------------------------------------------------------------
    -- CHECK EXISTING IMAGE
    ------------------------------------------------------------------------
    BEGIN
        SELECT image_id
        INTO   l_image_id
        FROM   per_images
        WHERE  parent_id  = l_person_id
        AND    table_name = lc_table_name;

        l_action := 'UPDATE';

    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            l_action := 'INSERT';

            INSERT INTO per_images (
                image_id,
                parent_id,
                table_name,
                image
            )
            VALUES (
                per_images_s.NEXTVAL,
                l_person_id,
                lc_table_name,
                EMPTY_BLOB()
            )
            RETURNING image_id INTO l_image_id;
    END;

    ------------------------------------------------------------------------
    -- TRANSFER IMAGE
    ------------------------------------------------------------------------
    l_transfer_ret := PER_IMAGE_UPLOAD_PKG.Transfer(
                          file_id       => l_file_id,
                          image_id      => l_image_id,
                          connectString => NULL,
                          un            => NULL,
                          pw            => NULL,
                          msg           => l_transfer_msg
                      );

    IF NVL(l_transfer_ret, 0) != 1 THEN
        RAISE ex_transfer_failed;
    END IF;

    ------------------------------------------------------------------------
    -- CLEANUP
    ------------------------------------------------------------------------
    UPDATE fnd_lobs
    SET    expiration_date = SYSDATE
    WHERE  file_id = l_file_id;

    COMMIT;

    ------------------------------------------------------------------------
    -- SUCCESS
    ------------------------------------------------------------------------
    x_return_status := lc_success;
    x_msg_data := 'SUCCESS: Image '
                  || l_action
                  || 'ED for '
                  || l_employee_num
                  || ' - '
                  || l_full_name;

    OPEN p_recordset FOR
        SELECT l_person_id person_id,
               l_employee_num employee_number,
               l_full_name full_name,
               l_image_id image_id,
               ROUND(l_blob_len/1024,2) image_size_kb,
               l_action operation,
               SYSDATE updated_on,
               x_return_status status,
               x_msg_data message
        FROM dual;

------------------------------------------------------------------------
-- EXCEPTION HANDLING
------------------------------------------------------------------------
EXCEPTION

    WHEN ex_no_identifier THEN
        ROLLBACK;
        x_return_status := lc_error;
        x_msg_data := 'Provide emp_num / email / username';
        OPEN p_recordset FOR SELECT NULL,NULL,NULL,NULL,NULL,NULL,SYSDATE,x_return_status,x_msg_data FROM dual;

    WHEN ex_no_image THEN
        ROLLBACK;
        x_return_status := lc_error;
        x_msg_data := 'Image is NULL or empty';
        OPEN p_recordset FOR SELECT NULL,NULL,NULL,NULL,NULL,NULL,SYSDATE,x_return_status,x_msg_data FROM dual;

    WHEN ex_person_not_found THEN
        ROLLBACK;
        x_return_status := lc_error;
        x_msg_data := 'Employee not found';
        OPEN p_recordset FOR SELECT NULL,NULL,NULL,NULL,NULL,NULL,SYSDATE,x_return_status,x_msg_data FROM dual;

    WHEN ex_transfer_failed THEN
        ROLLBACK;
        x_return_status := lc_error;
        x_msg_data := 'Image transfer failed: '||l_transfer_msg;
        OPEN p_recordset FOR SELECT NULL,NULL,NULL,NULL,NULL,NULL,SYSDATE,x_return_status,x_msg_data FROM dual;

    WHEN OTHERS THEN
        ROLLBACK;
        x_return_status := lc_error;
        x_msg_data := SQLERRM;
        OPEN p_recordset FOR SELECT NULL,NULL,NULL,NULL,NULL,NULL,SYSDATE,x_return_status,x_msg_data FROM dual;

END UpdateEmpImg;

PROCEDURE GetEmployeePendingActions (
    p_emp_num        IN  VARCHAR2,
    p_email          IN  VARCHAR2,
    p_username       IN  VARCHAR2,
    x_return_status  OUT VARCHAR2,
    x_msg_data       OUT VARCHAR2,
    p_recordset      OUT SYS_REFCURSOR
)
IS
    l_person_id   NUMBER;
    l_username    VARCHAR2(100);
BEGIN
    x_return_status := 'E';
    x_msg_data      := NULL;

    ------------------------------------------------------------------
    -- 1. Fetch PERSON_ID and USERNAME with strict priority
    ------------------------------------------------------------------
    BEGIN
        SELECT person_id, user_name
        INTO   l_person_id, l_username
        FROM (
            SELECT papf.person_id,
                   fu.user_name,
                   CASE 
                       WHEN fu.user_name = p_username THEN 1
                       WHEN papf.employee_number = p_emp_num AND fu.user_name IS NOT NULL THEN 2
                       WHEN papf.employee_number = p_emp_num THEN 3
                       WHEN papf.email_address = p_email AND fu.user_name IS NOT NULL THEN 4
                       WHEN papf.email_address = p_email THEN 5
                       ELSE 6
                   END as match_priority
            FROM   per_all_people_f papf
                   LEFT JOIN fnd_user fu
                       ON fu.employee_id = papf.person_id
            WHERE  (fu.user_name = p_username
                    OR (papf.employee_number = p_emp_num AND p_emp_num IS NOT NULL)
                    OR (papf.email_address = p_email AND p_email IS NOT NULL))
            AND    SYSDATE BETWEEN papf.effective_start_date 
                               AND papf.effective_end_date
            ORDER BY match_priority ASC
        )
        WHERE ROWNUM = 1;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            x_msg_data := 'Employee not found';
            RETURN;
        WHEN OTHERS THEN
            x_msg_data := 'Error fetching employee: ' || SQLERRM;
            RETURN;
    END;

    ------------------------------------------------------------------
    -- 2. Open cursor with corrected joins and filters
    ------------------------------------------------------------------
    OPEN p_recordset FOR
    ------------------------------------------------------------------
    -- 2. Open cursor with corrected joins and filters
    ------------------------------------------------------------------
    SELECT
        wn.notification_id,
        wn.message_type,
        wn.message_name,
        wn.subject,
        wn.status,
        wn.begin_date,
        wn.due_date,
        wn.priority,
        wn.from_user,
        wn.recipient_role,
        wn.more_info_role,
        wn.item_key,
        hats.transaction_id,

        ------------------------------------------------------------------
        -- NEW: how this notification reached the current recipient
        ------------------------------------------------------------------
        CASE
            -- Returned to the recipient for correction / more information.
            -- Standard WF "Request Information" stamps MORE_INFO_ROLE.
            WHEN wn.more_info_role IS NOT NULL
              -- OR wn.message_name LIKE 'XXOOREDO%RETURN%'  -- enable/adjust if RFC uses a custom message
                THEN 'RETURN_FOR_CORRECTION'

            -- Full hand-over: WF_NOTIFICATION.Transfer updates BOTH
            -- recipient_role and original_recipient, so it is
            -- indistinguishable from a fresh row without the action history.
            WHEN wc_last.last_action = 'TRANSFER'
                THEN 'TRANSFER'

            -- Delegation: WF_NOTIFICATION.Forward changes recipient_role
            -- but preserves original_recipient (reliable even w/o comments).
            WHEN wc_last.last_action = 'FORWARD'
              OR wn.recipient_role <> wn.original_recipient
                THEN 'FORWARD'

            -- Generated by the workflow for its original approver.
            ELSE 'NEW'
        END AS notification_origin,

        -- Additional required values
        MAX(CASE
                WHEN hatv.name = 'P_DOCUMENT_ID'
                THEN hatv.varchar2_value
            END) AS p_document_id,

        MAX(CASE
                WHEN hatv.name = 'P_WORKFLOW_TYPE'
                THEN hatv.varchar2_value
            END) AS p_workflow_type,

        -- All transaction values as JSON
        JSON_ARRAYAGG(
            JSON_OBJECT(
                'NAME'            VALUE hatv.name,
                'VARCHAR2_VALUE'  VALUE hatv.varchar2_value,
                'NUMBER_VALUE'    VALUE hatv.number_value,
                'DATE_VALUE'      VALUE TO_CHAR(hatv.date_value,
                                                'YYYY-MM-DD HH24:MI:SS')
            )
            RETURNING CLOB
        ) AS transaction_values_json

    FROM wf_notifications wn

    -- Join to master transaction table using both item_key and item_type (message_type)
    LEFT JOIN hr_api_transactions hat
           ON hat.item_key = wn.item_key
          AND hat.item_type = wn.message_type

    -- Join steps via transaction_id (relational key)
    LEFT JOIN hr_api_transaction_steps hats
           ON hats.transaction_id = hat.transaction_id

    LEFT JOIN hr_api_transaction_values hatv
           ON hatv.transaction_step_id = hats.transaction_step_id

    ------------------------------------------------------------------
    -- NEW: last routing action per notification (FORWARD / TRANSFER).
    -- Predicate lives INSIDE the inline view so the outer LEFT JOIN is
    -- not silently converted to an inner join. 1:1 on notification_id,
    -- so it does NOT fan out the row set or distort the JSON aggregate.
    ------------------------------------------------------------------
    LEFT JOIN (
        SELECT wc.notification_id,
               MAX(wc.action) KEEP (DENSE_RANK LAST
                                    ORDER BY wc.comment_date) AS last_action
        FROM   wf_comments wc
        WHERE  wc.action IS NOT NULL
        GROUP  BY wc.notification_id
    ) wc_last
           ON wc_last.notification_id = wn.notification_id

    WHERE wn.status = 'OPEN'
    AND   wn.recipient_role = l_username -- Filter strictly on resolved username
    and   nvl(wn.FROM_USER,'A') != 'SYSADMIN'     -- Filter out system notification
    and   wn.MAIL_STATUS !='FAILED'

    GROUP BY
        wn.notification_id,
        wn.message_type,
        wn.message_name,
        wn.subject,
        wn.status,
        wn.begin_date,
        wn.due_date,
        wn.priority,
        wn.from_user,
        wn.recipient_role,
        wn.original_recipient,   -- NEW (referenced by CASE)
        wn.more_info_role,
        wn.item_key,
        hats.transaction_id,
        wc_last.last_action      -- NEW (referenced by CASE)

    ORDER BY wn.NOTIFICATION_ID DESC;

    ------------------------------------------------------------------
    -- 3. Success
    ------------------------------------------------------------------
    x_return_status := 'S';
    x_msg_data      := 'Success';

EXCEPTION
    WHEN OTHERS THEN
        x_return_status := 'E';
        x_msg_data      := 'Unexpected error: ' || SQLERRM;
END GetEmployeePendingActions;



PROCEDURE ActionLeaveApproveReject
(
   p_notification_id    IN  NUMBER,
   p_action             IN  VARCHAR2,          -- 'APPROVE' or 'REJECT'
   p_comment            IN  VARCHAR2,
   x_return_status      OUT NOCOPY VARCHAR2,
   x_msg_data           OUT NOCOPY VARCHAR2,
   p_recordset          OUT SYS_REFCURSOR
)
IS
   -- ------------------------------------------------------------------
   -- 'RESULT' is the Workflow-reserved response attribute that maps to
   -- the notification activity's completion result -- do not change the
   -- attribute name. The lookup CODES, however, depend on the message's
   -- RESULT lookup type: standard WF approval uses APPROVED/REJECTED,
   -- many HR/SSHR AME messages use APPROVE/REJECT. VERIFY the codes with
   -- the diagnostic block below against the actual leave message before
   -- promoting past TEST -- a wrong code closes the notification but
   -- routes the process down the default/NULL branch.
   -- ------------------------------------------------------------------
   c_result_attr    CONSTANT VARCHAR2(30) := 'RESULT';
   c_approve_code   CONSTANT VARCHAR2(30) := 'APPROVE';
   c_reject_code    CONSTANT VARCHAR2(30) := 'REJECT';

   l_action         VARCHAR2(30);
   l_result_code    VARCHAR2(30);
   l_recipient_role wf_notifications.recipient_role%TYPE;
   l_status         wf_notifications.status%TYPE;
   l_message_name   wf_notifications.message_name%TYPE;
   l_message_type   wf_notifications.message_type%TYPE;
   l_comment        VARCHAR2(4000);
   l_error_msg      VARCHAR2(2000);

   e_validation     EXCEPTION;

   -- Guarantee p_recordset is always fetchable (success or error path).
   PROCEDURE open_result IS
   BEGIN
      OPEN p_recordset FOR
         SELECT p_notification_id                         AS notification_id,
                x_return_status                           AS return_status,
                x_msg_data                                AS return_message,
                l_action                                  AS action_taken,
                l_result_code                             AS result_code,
                l_recipient_role                          AS responder_role,
                ( SELECT status
                    FROM wf_notifications
                   WHERE notification_id = p_notification_id ) AS notification_status
           FROM dual;
   END open_result;

BEGIN
   x_return_status := fnd_api.g_ret_sts_success;

   -- 1. Input validation -----------------------------------------------
   IF p_notification_id IS NULL THEN
      l_error_msg := 'p_notification_id is required.';
      RAISE e_validation;
   END IF;

   l_action := UPPER(TRIM(p_action));
   IF l_action NOT IN ('APPROVE','REJECT') THEN
      l_error_msg := 'p_action must be APPROVE or REJECT. Received: '||p_action;
      RAISE e_validation;
   END IF;

   l_comment := SUBSTRB(p_comment, 1, 4000);

   -- 2. Fetch notification and confirm it can be actioned --------------
   BEGIN
      SELECT recipient_role, status, message_name, message_type
        INTO l_recipient_role, l_status, l_message_name, l_message_type
        FROM wf_notifications
       WHERE notification_id = p_notification_id;
   EXCEPTION
      WHEN NO_DATA_FOUND THEN
         l_error_msg := 'Notification '||p_notification_id||' does not exist.';
         RAISE e_validation;
   END;

   IF l_status <> 'OPEN' THEN
      l_error_msg := 'Notification '||p_notification_id||' is not OPEN (status='
                     ||l_status||'); it cannot be actioned.';
      RAISE e_validation;
   END IF;

   IF l_recipient_role IS NULL THEN
      l_error_msg := 'Notification '||p_notification_id
                     ||' has no recipient_role; cannot determine responder.';
      RAISE e_validation;
   END IF;

   -- 3. Map action to the RESULT lookup code ---------------------------
   l_result_code := CASE l_action
                       WHEN 'APPROVE' THEN c_approve_code
                       WHEN 'REJECT'  THEN c_reject_code
                    END;

   -- 4. Stamp RESULT, then respond as the recipient role ---------------
   wf_notification.setattrtext
   (
      nid    => p_notification_id,
      aname  => c_result_attr,
      avalue => l_result_code
   );

   wf_notification.respond
   (
      nid             => p_notification_id,
      respond_comment => l_comment,
      responder       => l_recipient_role,
      action_source   => NULL
   );

   x_msg_data := 'Notification '||p_notification_id||' actioned as '||l_action
                 ||' (RESULT='||l_result_code||') by '||l_recipient_role||'.';

   open_result;

EXCEPTION
   WHEN e_validation THEN
      x_return_status := fnd_api.g_ret_sts_error;
      x_msg_data      := l_error_msg;
      open_result;
   WHEN OTHERS THEN
      x_return_status := fnd_api.g_ret_sts_unexp_error;
      x_msg_data      := 'Unexpected error responding to notification '
                         ||p_notification_id||': '||SQLERRM;
      open_result;
END ActionLeaveApproveReject;



END XXOOREDO_PEOPLE_APPS;