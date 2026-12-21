*&---------------------------------------------------------------------*
*& Report ZPO_ALV_ANALYSIS
*&---------------------------------------------------------------------*
*& Purchase Order Analysis Report with Interactive ALV
*& Author: Arup Mishra
*& Roll No: 23052229
*& Batch: computer science engineering
*& Date: 23 April 2026
*&---------------------------------------------------------------------*
*& This report demonstrates:
*& - SELECT with JOIN (avoiding SELECT in LOOP antipattern)
*& - Interactive ALV with multiple functions
*& - Field catalog, layout, and event handling
*& - Hotspot clicks, sorting, filtering, and totals
*&---------------------------------------------------------------------*

REPORT zpo_alv_analysis.

*----------------------------------------------------------------------*
* Type Definitions
*----------------------------------------------------------------------*
TYPES: BEGIN OF ty_po_data,
         ebeln       TYPE ekko-ebeln,      "PO Number
         bukrs       TYPE ekko-bukrs,      "Company Code
         bstyp       TYPE ekko-bstyp,      "Document Category
         bsart       TYPE ekko-bsart,      "Document Type
         lifnr       TYPE ekko-lifnr,      "Vendor
         name1       TYPE lfa1-name1,      "Vendor Name
         aedat       TYPE ekko-aedat,      "Creation Date
         ernam       TYPE ekko-ernam,      "Created By
         ebelp       TYPE ekpo-ebelp,      "Item Number
         matnr       TYPE ekpo-matnr,      "Material Number
         maktx       TYPE makt-maktx,      "Material Description
         werks       TYPE ekpo-werks,      "Plant
         menge       TYPE ekpo-menge,      "Quantity
         meins       TYPE ekpo-meins,      "Unit
         netpr       TYPE ekpo-netpr,      "Net Price
         netwr       TYPE ekpo-netwr,      "Net Value
         waers       TYPE ekko-waers,      "Currency
         status      TYPE char20,          "Custom Status
         days_old    TYPE int4,            "Days since creation
         color       TYPE char4,           "Row color
       END OF ty_po_data.

*----------------------------------------------------------------------*
* Internal Tables
*----------------------------------------------------------------------*
DATA: gt_po_data     TYPE TABLE OF ty_po_data,
      gt_fieldcat    TYPE slis_t_fieldcat_alv,
      gt_sort        TYPE slis_t_sortinfo_alv,
      gs_layout      TYPE slis_layout_alv,
      gs_variant     TYPE disvariant,
      gt_events      TYPE slis_t_event,
      gv_repid       TYPE sy-repid.

*----------------------------------------------------------------------*
* Selection Screen
*----------------------------------------------------------------------*
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  SELECT-OPTIONS: s_bukrs FOR ekko-bukrs,        "Company Code
                  s_lifnr FOR ekko-lifnr,        "Vendor
                  s_aedat FOR ekko-aedat DEFAULT sy-datum - 365 TO sy-datum,  "Date Range
                  s_bsart FOR ekko-bsart,        "Document Type
                  s_matnr FOR ekpo-matnr,        "Material
                  s_werks FOR ekpo-werks.        "Plant
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-002.
  PARAMETERS: p_var TYPE disvariant-variant.     "Layout Variant
SELECTION-SCREEN END OF BLOCK b2.

*----------------------------------------------------------------------*
* Initialization
*----------------------------------------------------------------------*
INITIALIZATION.
  gv_repid = sy-repid.
  TEXT-001 = 'Selection Criteria'.
  TEXT-002 = 'Display Options'.

*----------------------------------------------------------------------*
* At Selection Screen on Value Request
*----------------------------------------------------------------------*
AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_var.
  PERFORM f4_variant.

*----------------------------------------------------------------------*
* Start of Selection
*----------------------------------------------------------------------*
START-OF-SELECTION.
  PERFORM fetch_data.
  PERFORM process_data.
  PERFORM display_alv.

*&---------------------------------------------------------------------*
*& Form fetch_data
*&---------------------------------------------------------------------*
*  Fetch data using JOIN - Best Practice (Avoiding SELECT in LOOP)
*----------------------------------------------------------------------*
FORM fetch_data.
  
  " Using JOIN to fetch data in single SELECT - Performance Optimized
  SELECT ekko~ebeln
         ekko~bukrs
         ekko~bstyp
         ekko~bsart
         ekko~lifnr
         lfa1~name1
         ekko~aedat
         ekko~ernam
         ekpo~ebelp
         ekpo~matnr
         makt~maktx
         ekpo~werks
         ekpo~menge
         ekpo~meins
         ekpo~netpr
         ekpo~netwr
         ekko~waers
    INTO CORRESPONDING FIELDS OF TABLE gt_po_data
    FROM ekko
    INNER JOIN ekpo ON ekko~ebeln = ekpo~ebeln
    INNER JOIN lfa1 ON ekko~lifnr = lfa1~lifnr
    LEFT OUTER JOIN makt ON ekpo~matnr = makt~matnr
                        AND makt~spras = sy-langu
    WHERE ekko~bukrs IN s_bukrs
      AND ekko~lifnr IN s_lifnr
      AND ekko~aedat IN s_aedat
      AND ekko~bsart IN s_bsart
      AND ekpo~matnr IN s_matnr
      AND ekpo~werks IN s_werks.

  IF sy-subrc = 0.
    MESSAGE i001(00) WITH 'Data fetched successfully:' lines( gt_po_data ) 'records'.
  ELSE.
    MESSAGE e001(00) WITH 'No data found for selection criteria'.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form process_data
*&---------------------------------------------------------------------*
*  Process and enrich data with custom logic
*----------------------------------------------------------------------*
FORM process_data.
  
  DATA: lv_days TYPE int4.
  
  FIELD-SYMBOLS: <fs_po> TYPE ty_po_data.
  
  LOOP AT gt_po_data ASSIGNING <fs_po>.
    
    " Calculate days since creation
    <fs_po>-days_old = sy-datum - <fs_po>-aedat.
    
    " Determine status based on business logic
    IF <fs_po>-days_old <= 30.
      <fs_po>-status = 'Recent'.
      <fs_po>-color = 'C510'.  " Green
    ELSEIF <fs_po>-days_old <= 90.
      <fs_po>-status = 'Normal'.
      <fs_po>-color = 'C310'.  " Yellow
    ELSEIF <fs_po>-days_old <= 180.
      <fs_po>-status = 'Old'.
      <fs_po>-color = 'C610'.  " Orange
    ELSE.
      <fs_po>-status = 'Very Old'.
      <fs_po>-color = 'C620'.  " Red
    ENDIF.
    
  ENDLOOP.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form display_alv
*&---------------------------------------------------------------------*
*  Display ALV Grid with all features
*----------------------------------------------------------------------*
FORM display_alv.
  
  PERFORM build_fieldcat.
  PERFORM build_layout.
  PERFORM build_sort.
  PERFORM build_events.
  
  " Display ALV List
  CALL FUNCTION 'REUSE_ALV_GRID_DISPLAY'
    EXPORTING
      i_callback_program       = gv_repid
      i_callback_pf_status_set = 'SET_PF_STATUS'
      i_callback_user_command  = 'USER_COMMAND'
      i_callback_top_of_page   = 'TOP_OF_PAGE'
      is_layout                = gs_layout
      it_fieldcat              = gt_fieldcat
      it_sort                  = gt_sort
      it_events                = gt_events
      i_save                   = 'A'
      is_variant               = gs_variant
    TABLES
      t_outtab                 = gt_po_data
    EXCEPTIONS
      program_error            = 1
      OTHERS                   = 2.

  IF sy-subrc <> 0.
    MESSAGE ID sy-msgid TYPE sy-msgty NUMBER sy-msgno
            WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form build_fieldcat
*&---------------------------------------------------------------------*
*  Build field catalog for ALV
*----------------------------------------------------------------------*
FORM build_fieldcat.
  
  DATA: ls_fieldcat TYPE slis_fieldcat_alv.
  
  CLEAR: gt_fieldcat.
  
  " PO Number - with hotspot
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'EBELN'.
  ls_fieldcat-seltext_l  = 'Purchase Order'.
  ls_fieldcat-seltext_m  = 'PO Number'.
  ls_fieldcat-seltext_s  = 'PO'.
  ls_fieldcat-col_pos    = 1.
  ls_fieldcat-key        = 'X'.
  ls_fieldcat-hotspot    = 'X'.
  ls_fieldcat-outputlen  = 10.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Item Number
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'EBELP'.
  ls_fieldcat-seltext_l  = 'Item Number'.
  ls_fieldcat-seltext_m  = 'Item'.
  ls_fieldcat-seltext_s  = 'Item'.
  ls_fieldcat-col_pos    = 2.
  ls_fieldcat-key        = 'X'.
  ls_fieldcat-outputlen  = 5.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Company Code
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'BUKRS'.
  ls_fieldcat-seltext_l  = 'Company Code'.
  ls_fieldcat-seltext_m  = 'Co.Code'.
  ls_fieldcat-seltext_s  = 'CoCD'.
  ls_fieldcat-col_pos    = 3.
  ls_fieldcat-outputlen  = 6.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Vendor
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'LIFNR'.
  ls_fieldcat-seltext_l  = 'Vendor Number'.
  ls_fieldcat-seltext_m  = 'Vendor'.
  ls_fieldcat-seltext_s  = 'Vend'.
  ls_fieldcat-col_pos    = 4.
  ls_fieldcat-hotspot    = 'X'.
  ls_fieldcat-outputlen  = 10.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Vendor Name
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'NAME1'.
  ls_fieldcat-seltext_l  = 'Vendor Name'.
  ls_fieldcat-seltext_m  = 'Vendor Name'.
  ls_fieldcat-seltext_s  = 'Name'.
  ls_fieldcat-col_pos    = 5.
  ls_fieldcat-outputlen  = 25.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Material Number
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'MATNR'.
  ls_fieldcat-seltext_l  = 'Material Number'.
  ls_fieldcat-seltext_m  = 'Material'.
  ls_fieldcat-seltext_s  = 'Mat'.
  ls_fieldcat-col_pos    = 6.
  ls_fieldcat-outputlen  = 18.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Material Description
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'MAKTX'.
  ls_fieldcat-seltext_l  = 'Material Description'.
  ls_fieldcat-seltext_m  = 'Description'.
  ls_fieldcat-seltext_s  = 'Desc'.
  ls_fieldcat-col_pos    = 7.
  ls_fieldcat-outputlen  = 30.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Plant
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'WERKS'.
  ls_fieldcat-seltext_l  = 'Plant'.
  ls_fieldcat-seltext_m  = 'Plant'.
  ls_fieldcat-seltext_s  = 'Plnt'.
  ls_fieldcat-col_pos    = 8.
  ls_fieldcat-outputlen  = 6.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Quantity
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'MENGE'.
  ls_fieldcat-seltext_l  = 'Quantity'.
  ls_fieldcat-seltext_m  = 'Quantity'.
  ls_fieldcat-seltext_s  = 'Qty'.
  ls_fieldcat-col_pos    = 9.
  ls_fieldcat-do_sum     = 'X'.
  ls_fieldcat-outputlen  = 13.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Unit
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'MEINS'.
  ls_fieldcat-seltext_l  = 'Unit of Measure'.
  ls_fieldcat-seltext_m  = 'Unit'.
  ls_fieldcat-seltext_s  = 'Un'.
  ls_fieldcat-col_pos    = 10.
  ls_fieldcat-outputlen  = 5.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Net Price
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'NETPR'.
  ls_fieldcat-seltext_l  = 'Net Price'.
  ls_fieldcat-seltext_m  = 'Price'.
  ls_fieldcat-seltext_s  = 'Price'.
  ls_fieldcat-col_pos    = 11.
  ls_fieldcat-outputlen  = 15.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Net Value
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'NETWR'.
  ls_fieldcat-seltext_l  = 'Net Value'.
  ls_fieldcat-seltext_m  = 'Net Value'.
  ls_fieldcat-seltext_s  = 'Value'.
  ls_fieldcat-col_pos    = 12.
  ls_fieldcat-do_sum     = 'X'.
  ls_fieldcat-outputlen  = 15.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Currency
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'WAERS'.
  ls_fieldcat-seltext_l  = 'Currency'.
  ls_fieldcat-seltext_m  = 'Currency'.
  ls_fieldcat-seltext_s  = 'Curr'.
  ls_fieldcat-col_pos    = 13.
  ls_fieldcat-outputlen  = 5.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Creation Date
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'AEDAT'.
  ls_fieldcat-seltext_l  = 'Creation Date'.
  ls_fieldcat-seltext_m  = 'Created On'.
  ls_fieldcat-seltext_s  = 'Date'.
  ls_fieldcat-col_pos    = 14.
  ls_fieldcat-outputlen  = 10.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Days Old
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'DAYS_OLD'.
  ls_fieldcat-seltext_l  = 'Days Since Creation'.
  ls_fieldcat-seltext_m  = 'Days Old'.
  ls_fieldcat-seltext_s  = 'Days'.
  ls_fieldcat-col_pos    = 15.
  ls_fieldcat-outputlen  = 6.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Status
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'STATUS'.
  ls_fieldcat-seltext_l  = 'PO Status'.
  ls_fieldcat-seltext_m  = 'Status'.
  ls_fieldcat-seltext_s  = 'Stat'.
  ls_fieldcat-col_pos    = 16.
  ls_fieldcat-outputlen  = 10.
  APPEND ls_fieldcat TO gt_fieldcat.
  
  " Created By
  CLEAR ls_fieldcat.
  ls_fieldcat-fieldname  = 'ERNAM'.
  ls_fieldcat-seltext_l  = 'Created By'.
  ls_fieldcat-seltext_m  = 'Created By'.
  ls_fieldcat-seltext_s  = 'User'.
  ls_fieldcat-col_pos    = 17.
  ls_fieldcat-outputlen  = 12.
  APPEND ls_fieldcat TO gt_fieldcat.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form build_layout
*&---------------------------------------------------------------------*
*  Build layout settings for ALV
*----------------------------------------------------------------------*
FORM build_layout.
  
  gs_layout-zebra             = 'X'.    " Alternate row colors
  gs_layout-colwidth_optimize = 'X'.    " Optimize column width
  gs_layout-info_fieldname    = 'COLOR'. " Row color field
  gs_layout-box_fieldname     = 'SEL'.  " Checkbox for selection
  
  " Set variant
  gs_variant-report = gv_repid.
  gs_variant-variant = p_var.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form build_sort
*&---------------------------------------------------------------------*
*  Build sort criteria
*----------------------------------------------------------------------*
FORM build_sort.
  
  DATA: ls_sort TYPE slis_sortinfo_alv.
  
  CLEAR: gt_sort.
  
  " Sort by PO Number
  ls_sort-fieldname = 'EBELN'.
  ls_sort-up = 'X'.
  ls_sort-subtot = 'X'.
  APPEND ls_sort TO gt_sort.
  
  " Sort by Item Number
  ls_sort-fieldname = 'EBELP'.
  ls_sort-up = 'X'.
  APPEND ls_sort TO gt_sort.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form build_events
*&---------------------------------------------------------------------*
*  Build event table
*----------------------------------------------------------------------*
FORM build_events.
  
  DATA: ls_event TYPE slis_alv_event.
  
  CALL FUNCTION 'REUSE_ALV_EVENTS_GET'
    EXPORTING
      i_list_type = 0
    IMPORTING
      et_events   = gt_events.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form f4_variant
*&---------------------------------------------------------------------*
*  F4 help for layout variant
*----------------------------------------------------------------------*
FORM f4_variant.
  
  DATA: ls_variant TYPE disvariant.
  
  ls_variant-report = gv_repid.
  
  CALL FUNCTION 'REUSE_ALV_VARIANT_F4'
    EXPORTING
      is_variant = ls_variant
      i_save     = 'A'
    IMPORTING
      es_variant = ls_variant
    EXCEPTIONS
      OTHERS     = 1.
  
  IF sy-subrc = 0.
    p_var = ls_variant-variant.
  ENDIF.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form set_pf_status
*&---------------------------------------------------------------------*
*  Set PF Status (Menu bar and toolbar)
*----------------------------------------------------------------------*
FORM set_pf_status USING rt_extab TYPE slis_t_extab.
  SET PF-STATUS 'STANDARD'.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form user_command
*&---------------------------------------------------------------------*
*  Handle user commands and interactions
*----------------------------------------------------------------------*
FORM user_command USING r_ucomm LIKE sy-ucomm
                        rs_selfield TYPE slis_selfield.
  
  CASE r_ucomm.
    WHEN '&IC1'.  " Double-click or hotspot click
      IF rs_selfield-fieldname = 'EBELN'.
        " Navigate to PO display transaction
        SET PARAMETER ID 'BES' FIELD rs_selfield-value.
        CALL TRANSACTION 'ME23N' AND SKIP FIRST SCREEN.
      ELSEIF rs_selfield-fieldname = 'LIFNR'.
        " Navigate to vendor display
        SET PARAMETER ID 'LIF' FIELD rs_selfield-value.
        CALL TRANSACTION 'MK03' AND SKIP FIRST SCREEN.
      ENDIF.
      
    WHEN 'EXPORT'.
      " Custom export function
      MESSAGE 'Export functionality' TYPE 'I'.
      
    WHEN OTHERS.
      " Handle other commands
  ENDCASE.
  
  rs_selfield-refresh = 'X'.

ENDFORM.

*&---------------------------------------------------------------------*
*& Form top_of_page
*&---------------------------------------------------------------------*
*  Display header information
*----------------------------------------------------------------------*
FORM top_of_page.
  
  DATA: lt_header TYPE slis_t_listheader,
        ls_header TYPE slis_listheader.
  
  " Title
  CLEAR ls_header.
  ls_header-typ  = 'H'.
  ls_header-info = 'Purchase Order Analysis Report'.
  APPEND ls_header TO lt_header.
  
  " Date
  CLEAR ls_header.
  ls_header-typ  = 'S'.
  ls_header-key  = 'Report Date:'.
  WRITE sy-datum TO ls_header-info.
  APPEND ls_header TO lt_header.
  
  " User
  CLEAR ls_header.
  ls_header-typ  = 'S'.
  ls_header-key  = 'User:'.
  ls_header-info = sy-uname.
  APPEND ls_header TO lt_header.
  
  " Record count
  CLEAR ls_header.
  ls_header-typ  = 'S'.
  ls_header-key  = 'Total Records:'.
  ls_header-info = lines( gt_po_data ).
  CONDENSE ls_header-info.
  APPEND ls_header TO lt_header.
  
  CALL FUNCTION 'REUSE_ALV_COMMENTARY_WRITE'
    EXPORTING
      it_list_commentary = lt_header.

ENDFORM.
