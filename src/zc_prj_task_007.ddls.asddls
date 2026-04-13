@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Projection Child'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
define view entity ZC_PRJ_TASK_007
  as projection on ZI_PRJ_TASK_007
{
  key task_id,
      project_id,
      task_name,
      assigned_to,
      status,

      _Project  
}
