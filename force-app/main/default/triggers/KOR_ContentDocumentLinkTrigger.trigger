/**
 * @description : trigger on object ContentDocumentLink
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Jul-21-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Jul-21-2025     thanhdang.nguyen@daeunextier.com    created
 */
trigger KOR_ContentDocumentLinkTrigger on ContentDocumentLink (after insert, after delete) {

    npsp.TDTM_Config_API.run(
        Trigger.isBefore,
        Trigger.isAfter,
        Trigger.isInsert,
        Trigger.isUpdate,
        Trigger.isDelete,
        Trigger.isUndelete,
        Trigger.new,
        Trigger.old,
        Schema.SObjectType.ContentDocumentLink);
}