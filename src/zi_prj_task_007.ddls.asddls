@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Child'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_PRJ_TASK_007
  as select from zprj_task_007
  association to parent ZI_PRJ_HDR_007 as _Project
    on $projection.project_id = _Project.project_id
{
  key task_id,
      project_id,
      task_name,
      assigned_to,
      status,

      _Project
}
