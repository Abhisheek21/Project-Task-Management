@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Project Header'

define root view entity ZI_PRJ_HDR_007
  as select from zprj_hdr_007
  composition [0..*] of ZI_PRJ_TASK_007 as _Task
{
  @EndUserText.label: 'Project ID'
  key project_id,

  @EndUserText.label: 'Project Name'
  project_name,

  @EndUserText.label: 'Start Date'
  start_date,

  @EndUserText.label: 'End Date'
  end_date,

  @EndUserText.label: 'Status'
  status,

  // Criticality
  case status
    when 'Completed' then 3
    when 'Pending'   then 1
    else 2
  end as status_criticality,

  _Task
}
