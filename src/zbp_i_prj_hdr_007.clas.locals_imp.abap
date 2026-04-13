" ==============================================================================
" 1. LOCAL BUFFER CLASS (Must be at the very top of the file!)
" ==============================================================================
CLASS lcl_buffer DEFINITION.
  PUBLIC SECTION.
    CLASS-DATA: gt_create_hdr  TYPE TABLE OF zprj_hdr_007,
                gt_update_hdr  TYPE TABLE OF zprj_hdr_007,
                gt_delete_hdr  TYPE TABLE OF zprj_hdr_007,
                gt_create_task TYPE TABLE OF zprj_task_007,
                gt_update_task TYPE TABLE OF zprj_task_007,
                gt_delete_task TYPE TABLE OF zprj_task_007.
ENDCLASS.

" ==============================================================================
" 2. HANDLER CLASS FOR HEADER
" ==============================================================================
CLASS lhc_ZI_PRJ_HDR_007 DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR zi_prj_hdr_007 RESULT result.
    METHODS create FOR MODIFY
      IMPORTING entities FOR CREATE zi_prj_hdr_007.
    METHODS update FOR MODIFY
      IMPORTING entities FOR UPDATE zi_prj_hdr_007.
    METHODS delete FOR MODIFY
      IMPORTING keys FOR DELETE zi_prj_hdr_007.
    METHODS read FOR READ
      IMPORTING keys FOR READ zi_prj_hdr_007 RESULT result.
    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK zi_prj_hdr_007.
    METHODS rba_Task FOR READ
      IMPORTING keys_rba FOR READ zi_prj_hdr_007\_Task FULL result_requested RESULT result LINK association_links.
    METHODS cba_Task FOR MODIFY
      IMPORTING entities_cba FOR CREATE zi_prj_hdr_007\_Task.
ENDCLASS.

CLASS lhc_ZI_PRJ_HDR_007 IMPLEMENTATION.

  METHOD get_instance_authorizations.
    LOOP AT keys INTO DATA(ls_key).
      APPEND VALUE #(
        %tky    = ls_key-%tky
        %update = if_abap_behv=>auth-allowed
        %delete = if_abap_behv=>auth-allowed
      ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD create.
    LOOP AT entities INTO DATA(ls_entity).
      DATA(ls_data) = CORRESPONDING zprj_hdr_007( ls_entity ).
      ls_data-client = sy-mandt.

      " Generate an ID if the UI didn't provide one
      IF ls_data-project_id IS INITIAL.
        TRY.
            ls_data-project_id = cl_system_uuid=>create_uuid_x16_static( ).
          CATCH cx_uuid_error.
        ENDTRY.
      ENDIF.

      " Store in global buffer via local class
      APPEND ls_data TO lcl_buffer=>gt_create_hdr.

      " Map back to RAP framework
      APPEND VALUE #( %cid       = ls_entity-%cid
                      project_id = ls_data-project_id ) TO mapped-zi_prj_hdr_007.
    ENDLOOP.
  ENDMETHOD.

  METHOD update.
    LOOP AT entities INTO DATA(ls_entity).
      DATA(ls_data) = CORRESPONDING zprj_hdr_007( ls_entity ).
      APPEND ls_data TO lcl_buffer=>gt_update_hdr.
    ENDLOOP.
  ENDMETHOD.

  METHOD delete.
    LOOP AT keys INTO DATA(ls_key).
      APPEND VALUE #( project_id = ls_key-project_id ) TO lcl_buffer=>gt_delete_hdr.
    ENDLOOP.
  ENDMETHOD.

  METHOD read.
    IF keys IS NOT INITIAL.
      SELECT * FROM zprj_hdr_007
        FOR ALL ENTRIES IN @keys
        WHERE project_id = @keys-project_id
        INTO TABLE @DATA(lt_data).

      result = CORRESPONDING #( lt_data ).
    ENDIF.
  ENDMETHOD.

  METHOD lock.
  ENDMETHOD.

  METHOD rba_Task.
    DATA lt_task TYPE TABLE OF zprj_task_007.

    IF keys_rba IS NOT INITIAL.
      " Get tasks based on project_id
      SELECT * FROM zprj_task_007
        FOR ALL ENTRIES IN @keys_rba
        WHERE project_id = @keys_rba-project_id
        INTO TABLE @lt_task.

      result = CORRESPONDING #( lt_task ).
    ENDIF.
  ENDMETHOD.

  METHOD cba_Task.
    LOOP AT entities_cba INTO DATA(ls_entity).
      LOOP AT ls_entity-%target INTO DATA(ls_target).
        DATA(ls_task) = VALUE zprj_task_007(
            client       = sy-mandt
            task_id      = ls_target-task_id
            project_id   = ls_entity-project_id
            task_name    = ls_target-task_name
            assigned_to  = ls_target-assigned_to
            status       = ls_target-status ).

        " Generate Task ID if blank
        IF ls_task-task_id IS INITIAL.
          TRY.
              ls_task-task_id = cl_system_uuid=>create_uuid_x16_static( ).
            CATCH cx_uuid_error.
          ENDTRY.
        ENDIF.

        " Store in buffer via local class
        APPEND ls_task TO lcl_buffer=>gt_create_task.

        " Map child key to framework
        APPEND VALUE #( %cid    = ls_target-%cid
                        task_id = ls_task-task_id ) TO mapped-zi_prj_task_007.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

" ==============================================================================
" 3. HANDLER CLASS FOR TASK (CHILD ENTITY)
" ==============================================================================
CLASS lhc_zi_prj_task_007 DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS update FOR MODIFY
      IMPORTING entities FOR UPDATE zi_prj_task_007.

    METHODS delete FOR MODIFY
      IMPORTING keys FOR DELETE zi_prj_task_007.

    METHODS read FOR READ
      IMPORTING keys FOR READ zi_prj_task_007 RESULT result.

    METHODS rba_Project FOR READ
      IMPORTING keys_rba FOR READ zi_prj_task_007\_Project FULL result_requested RESULT result LINK association_links.
ENDCLASS.

CLASS lhc_zi_prj_task_007 IMPLEMENTATION.

  METHOD update.
    LOOP AT entities INTO DATA(ls_entity).
      DATA(ls_task) = CORRESPONDING zprj_task_007( ls_entity ).
      " Store in the specific Task Update buffer
      APPEND ls_task TO lcl_buffer=>gt_update_task.
    ENDLOOP.
  ENDMETHOD.

  METHOD delete.
    LOOP AT keys INTO DATA(ls_key).
      " Store in the specific Task Delete buffer
      APPEND VALUE #( task_id = ls_key-task_id ) TO lcl_buffer=>gt_delete_task.
    ENDLOOP.
  ENDMETHOD.

  METHOD read.
    IF keys IS NOT INITIAL.
      SELECT * FROM zprj_task_007
        FOR ALL ENTRIES IN @keys
        WHERE task_id = @keys-task_id
        INTO TABLE @DATA(lt_tasks).

      result = CORRESPONDING #( lt_tasks ).
    ENDIF.
  ENDMETHOD.

  METHOD rba_Project.
    IF keys_rba IS NOT INITIAL.
      " First, fetch the task to get its parent project_id
      SELECT task_id, project_id FROM zprj_task_007
        FOR ALL ENTRIES IN @keys_rba
        WHERE task_id = @keys_rba-task_id
        INTO TABLE @DATA(lt_task_links).

      IF lt_task_links IS NOT INITIAL.
        " Now, fetch the project details using the found project_ids
        SELECT * FROM zprj_hdr_007
          FOR ALL ENTRIES IN @lt_task_links
          WHERE project_id = @lt_task_links-project_id
          INTO TABLE @DATA(lt_projects).

        result = CORRESPONDING #( lt_projects ).
      ENDIF.
    ENDIF.
  ENDMETHOD.

ENDCLASS.

" ==============================================================================
" 4. SAVER CLASS (Execution of Database Operations)
" ==============================================================================
CLASS lsc_ZI_PRJ_HDR_007 DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save REDEFINITION.
    METHODS cleanup REDEFINITION.
ENDCLASS.

CLASS lsc_ZI_PRJ_HDR_007 IMPLEMENTATION.

  METHOD save.

    " --- HEADER OPERATIONS ---
    IF lcl_buffer=>gt_create_hdr IS NOT INITIAL.
      INSERT zprj_hdr_007 FROM TABLE @lcl_buffer=>gt_create_hdr.
    ENDIF.

    IF lcl_buffer=>gt_update_hdr IS NOT INITIAL.
      MODIFY zprj_hdr_007 FROM TABLE @lcl_buffer=>gt_update_hdr.
    ENDIF.

    IF lcl_buffer=>gt_delete_hdr IS NOT INITIAL.
      LOOP AT lcl_buffer=>gt_delete_hdr INTO DATA(ls_del_hdr).
        DELETE FROM zprj_hdr_007 WHERE project_id = @ls_del_hdr-project_id.
      ENDLOOP.
    ENDIF.

    " --- TASK OPERATIONS ---
    IF lcl_buffer=>gt_create_task IS NOT INITIAL.
      INSERT zprj_task_007 FROM TABLE @lcl_buffer=>gt_create_task.
    ENDIF.

    IF lcl_buffer=>gt_update_task IS NOT INITIAL.
      MODIFY zprj_task_007 FROM TABLE @lcl_buffer=>gt_update_task.
    ENDIF.

    IF lcl_buffer=>gt_delete_task IS NOT INITIAL.
      LOOP AT lcl_buffer=>gt_delete_task INTO DATA(ls_del_task).
        DELETE FROM zprj_task_007 WHERE task_id = @ls_del_task-task_id.
      ENDLOOP.
    ENDIF.

  ENDMETHOD.

  METHOD cleanup.
    " Clear ALL buffers to prevent duplicate saves across transactions
    CLEAR: lcl_buffer=>gt_create_hdr,
           lcl_buffer=>gt_update_hdr,
           lcl_buffer=>gt_delete_hdr,
           lcl_buffer=>gt_create_task,
           lcl_buffer=>gt_update_task,
           lcl_buffer=>gt_delete_task.
  ENDMETHOD.

ENDCLASS.
