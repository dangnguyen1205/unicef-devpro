declare module "@salesforce/apex/KOR_SoftphoneController.getContact" {
  export default function getContact(param: {sPhoneNo: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_SoftphoneController.getOmniChannelStatus" {
  export default function getOmniChannelStatus(): Promise<any>;
}
declare module "@salesforce/apex/KOR_SoftphoneController.createIBCase" {
  export default function createIBCase(param: {sPhoneNo: any, callId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_SoftphoneController.checkLoginInfo" {
  export default function checkLoginInfo(param: {ctiId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_SoftphoneController.createOBCase" {
  export default function createOBCase(param: {contactId: any, caseId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_SoftphoneController.updateCallStartTime" {
  export default function updateCallStartTime(param: {caseId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_SoftphoneController.doEndCall" {
  export default function doEndCall(param: {caseId: any, mandateId: any, fileName: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_SoftphoneController.getDonorId" {
  export default function getDonorId(param: {caseId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_SoftphoneController.getRecPathFileName" {
  export default function getRecPathFileName(param: {callId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_SoftphoneController.updateCallId" {
  export default function updateCallId(param: {caseId: any, callId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_SoftphoneController.linkCaseToContact" {
  export default function linkCaseToContact(param: {caseId: any, contactId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_SoftphoneController.createSubCase" {
  export default function createSubCase(param: {caseId: any, phoneNumber: any}): Promise<any>;
}
