declare module "@salesforce/apex/KOR_AssignObToAgentController.getCaseData" {
  export default function getCaseData(param: {fieldApiNames: any, attemptCount: any, ownerId: any, campaignId: any, searchText: any, selectedGroup: any, contactStatus: any, contactResult: any, startDate: any, endDate: any, sortBy: any, sortDirection: any, offsetSize: any, limitSize: any, cursorString: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_AssignObToAgentController.loadMoreRecords" {
  export default function loadMoreRecords(param: {offset: any, batchSize: any, cursor: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_AssignObToAgentController.doInit" {
  export default function doInit(param: {campaignId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_AssignObToAgentController.assignCasesToAgents" {
  export default function assignCasesToAgents(param: {assignments: any}): Promise<any>;
}
