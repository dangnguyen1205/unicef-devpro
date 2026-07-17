/**
 * @description : interface log object wrapper
 * @author      : thanhdang.nguyen@daeunextier.com
 * @date        : Jul-31-2025
 * @modLogs:
    ver     date            author                              modification
    1.0     Jul-31-2025     thanhdang.nguyen@daeunextier.com    created
 */
public with sharing class KOR_InterfaceLogWrapper {
    public Id interfaceServiceMasterId      { get; set; }
    public String interfaceId               { get; set; }
    public Integer requestCount             { get; set; }
    public Integer responseCount            { get; set; }

    public Datetime requestDate             { get; set; }
    public Datetime responseDate            { get; set; }
    public String requestParameter          { get; set; }
    public String responseParameter         { get; set; }
    public Long runTime                     { get; set; }

    public String transactionNo            { get; set; }
    public String requestType               { get; set; }
    public String workType                  { get; set; }
    public String runResult                 { get; set; }
    public String errorMessage              { get; set; }
}