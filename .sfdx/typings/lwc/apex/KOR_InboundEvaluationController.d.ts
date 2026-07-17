declare module "@salesforce/apex/KOR_InboundEvaluationController.doInit" {
  export default function doInit(param: {evaType: any, recordId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_InboundEvaluationController.getCaseInfo" {
  export default function getCaseInfo(param: {recordId: any, evaType: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_InboundEvaluationController.saveEvaluations" {
  export default function saveEvaluations(param: {recordId: any, subItems: any, evaType: any, comment: any}): Promise<any>;
}
