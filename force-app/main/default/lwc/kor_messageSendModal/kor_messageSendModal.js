import { LightningElement, api, wire} from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';

import apexGetTemplateInfo from "@salesforce/apex/KOR_MessageSendModalController.getTemplateInfo";
import apexDoSendMessage   from "@salesforce/apex/KOR_MessageSendModalController.doSendMessage";
import apexGetTemplateList from "@salesforce/apex/KOR_MessageSendModalController.getTemplateList";
import apexGetContactInfo  from "@salesforce/apex/KOR_MessageSendModalController.getContactInfo";


import MAIN_CATEGORY from '@salesforce/schema/KOR_Template__c.KOR_Main_Category__c';
import SUB_CATEGORY  from '@salesforce/schema/KOR_Template__c.KOR_Sub_Category__c';

export default class Kor_messageSendModal extends LightningElement {
    @api recordId;
    isShowSpinner = true;

    /* Template Information */
    templateCode = null;
    templateType = 'Alimtalk'; // 알림톡으로 고정 

    listMainCategory   = [];
    listSubCategory    = [];
    listTemplateOption = [];
    listSubCatetoryOptions = [];

    contactInfo = {};

    initializeTemplate  = '';
    refinedTemplateBody = '';

    template;
    listTemplateVariable;
    listValueMapper;

    connectedCallback () {
        this.isShowSpinner = false;
    }

    // 현재 페이지 정보 조회
    @wire(CurrentPageReference)
    pageRef(data){
        if(data.attributes.apiName) {
            this.recordId = data.state.recordId;
            this.getContactInfo();
        }
    }
    
    @wire(getPicklistValues, {recordTypeId : '012000000000000AAA', fieldApiName : MAIN_CATEGORY})
    mainCategoryPicklistResults({ error, data }) {
        if(data) {
            this.listMainCategory = data.values;
            this.refs.mainCategory.value = this.listMainCategory[0].value;
        }
    }
    
    // 메인 카테고리 정보 조회
    @wire(getPicklistValues, {recordTypeId : '012000000000000AAA', fieldApiName : SUB_CATEGORY})
    suibCategoryPicklistResults({ error, data }) {
        if(data) {
            this.listSubCategory = data.values;
            this.listSubCatetoryOptions = this.listSubCategory.filter(item => item.validFor && item.validFor.length > 0 && item.validFor.includes(0));
            this.refs.subCategory.value = this.listSubCatetoryOptions[0].value;
            this.getTemplateList(this.refs.mainCategory.value, this.refs.subCategory.value);
        }
    }

    handleSend (event) {    
        this.doSendMessage();
    }

    handleCategoryChange (event) {
        const currentName = event.currentTarget.name;

        if(currentName == 'mainCategory') {
            const targetIndex = this.listMainCategory.findIndex(item => item.value === event.currentTarget.value);
            this.listSubCatetoryOptions = this.listSubCategory.filter(item => item.validFor && item.validFor.length > 0 && item.validFor.includes(targetIndex));
            this.refs.subCategory.value = this.listSubCatetoryOptions[0].value;
        }

        const mainCategory = this.refs.mainCategory.value;
        const subCategory  = this.refs.subCategory.value;
        this.getTemplateList(mainCategory, subCategory);
    }

    // 템플릿 변경 시 처리 
    handleTemplateChange (event) {
        this.templateCode = event.currentTarget.value;
        this.getTemplateInfo();
    }

    handleTemplateInitialize (event) {
        this.templateType = event.currentTarget.value;
        this.refs.receiverContact.value = (this.templateType != 'Email') ? this.contactInfo.contactMobile : this.contactInfo.contactEmail;
        if(this.templateType == 'Alimtalk') {
            this.getTemplateList(this.refs.mainCategory.value, this.refs.subCategory.value);
        }
        this.refineTemplateBody();
    }

    handleChangeVariable (event) {
        const currentTarget = event.currentTarget;
        var index = this.listValueMapper.findIndex(item => item.api == currentTarget.label);
        this.listValueMapper[index].value = currentTarget.value;
        this.refineTemplateBody();
    }


    getContactInfo() {
        const recordId = this.recordId;

        apexGetContactInfo({recordId})
        .then(result => {
            console.log('result : ', result);
            this.contactInfo = result;
        });
    }

    getTemplateList(mainCategory, subCategory) {
        console.log('getTemplateList access');

        if(!mainCategory || !subCategory) {
            return false;    
        }

        this.isShowSpinner = true;
        const templateType = this.templateType;
        const param = {templateType, mainCategory, subCategory};

        apexGetTemplateList(param)
        .then(result => {
            let optionTemplate = [{label : '--none--', value : ''}];
            for(let i in result) {
                optionTemplate.push({label : result[i].Name, value : result[i].KOR_Template_Code__c});
            }

            this.listTemplateOption = optionTemplate;
        })
        .finally(() => {
            this.isShowSpinner = false;
        });
    }

    doSendMessage() {
        console.log('doSendMessage access');
        this.isShowSpinner = true;
        try {
            let recordId        = this.contactInfo.contactId;
            let templateCode    = this.templateCode;
            let templateType    = this.templateType;
            let receiverName    = this.refs.receiverName.value;
            let receiverContact = this.refs.receiverContact.value;
            let messageBody     = this.refs.messageBody.value;
            let messageTitle    = (this.templateType == 'Email') ? this.refs.messageTitle.value : '';

            console.log('messageBody : ' + messageBody);
            apexDoSendMessage({recordId, templateCode, templateType, receiverName, receiverContact, messageTitle, messageBody})
            .then((result) => {
                console.log(result);
            }).finally(() => {
                this.isShowSpinner = false;
            })
        }
        catch (e) {
            console.log('doSendMessage error : ', e.message);
        }
        
    }

    getTemplateInfo () {
        try {
            let recordId = this.recordId;
            let templateCode = this.templateCode;

            const param = {recordId, templateCode};
            console.log('param : ', param);

            apexGetTemplateInfo(param).then((result) => {
                console.log('apexGetTemplateInfo result : ', result);
                try {
                    this.template = result.template;
                    this.listValueMapper = result.listValueMapper;
                    this.initializeTemplate  = this.template.KOR_Template_Content__c;
                    this.refinedTemplateBody = this.initializeTemplate;

                    for(var i in this.listValueMapper) {
                        if(this.listValueMapper[i].value) {
                            this.refinedTemplateBody = this.refinedTemplateBody.replace(this.listValueMapper[i].api, this.listValueMapper[i].value);
                        }
                    }
                }
                catch(e) {
                    console.log('apexGetTemplateInfo error : ', e.message);
                }


            }).catch((error) => {
                console.log(error);
            })
        }
        catch(e) {
            console.log('getTemplateInfo error : ', e.message);
        }
    
    }

    refineTemplateBody(){
        let templateBody = this.initializeTemplate;
        for(var i in this.listValueMapper) {
            if(this.listValueMapper[i].value) {
                templateBody = templateBody.replace(this.listValueMapper[i].api, this.listValueMapper[i].value);
            }
        }
        this.refinedTemplateBody = templateBody;
        console.log('this.refinedTemplateBody  : ', this.refinedTemplateBody );
    }

    get isTemplateVariableExist () {
        return this.listValueMapper && this.listValueMapper.length > 0;
    }

    get isAlimtalk () {
        return this.templateType == 'Alimtalk';
    }

    get isSMS () {
        return this.templateType == 'SMS';
    }
    
    get isEmail () {
        return this.templateType == 'Email';
    }

    get isEmail () {
        return this.templateType == 'Email';
    }


    get receiverContact() {
        return this.templateType != 'Email' ? this.contactInfo.contactMobile : this.contactInfo.contactEmail;
    }

    get senderContact() {
        return this.templateType != 'Email' ? '02-737-1004' : 'donor@unicef.or.kr';
    }

    get isNotSendableStatus() {
        return false;
        // return !this.receiverContact || !this.receiverContact.length > 0 || !this.refs || !this.refs.messageBody || !this.refs.messageBody.value || !this.refs.messageBody.value.length == 0;
    }

    get options () {
        let result = [];
        try {
            for(let i in this.listTemplate){
                result.push({label : this.listTemplate[i].Name, value : this.listTemplate[i].KOR_Template_Code__c});
            }
        }
        catch(e) {
            console.log('options error : ', options);
        }
        return result;
    }


}