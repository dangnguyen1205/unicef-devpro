declare module "@salesforce/apex/KOR_MessageSendModalController.getTemplateList" {
  export default function getTemplateList(param: {templateType: any, mainCategory: any, subCategory: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_MessageSendModalController.getTemplateInfo" {
  export default function getTemplateInfo(param: {recordId: any, templateCode: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_MessageSendModalController.doSendMessage" {
  export default function doSendMessage(param: {recordId: any, templateCode: any, templateType: any, receiverName: any, receiverContact: any, messageTitle: any, messageBody: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_MessageSendModalController.getContactInfo" {
  export default function getContactInfo(param: {recordId: any}): Promise<any>;
}
declare module "@salesforce/apex/KOR_MessageSendModalController.getInitData" {
  export default function getInitData(param: {recordId: any, templateType: any}): Promise<any>;
}
