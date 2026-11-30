#!/usr/bin/env python3
"""Builds the unsigned "Log payment" Back Tap shortcut.

It holds no address or key. On adding it, Shortcuts asks for one setup code
(copied from Pocket Money > Settings), shaped  address|public key|pm_log_ key.
CI signs the file with `shortcuts sign` so an iPhone will open it.
"""
import plistlib, sys, uuid

OBJ = "￼"

def uid():
    return str(uuid.uuid4()).upper()

def out(u, name):
    return {"OutputUUID": u, "Type": "ActionOutput", "OutputName": name}

def attach(u, name):
    return {"Value": out(u, name), "WFSerializationType": "WFTextTokenAttachment"}

def text(s, refs=None):
    """A text field. refs is a list of (uuid, name) for each OBJ in s."""
    ranges, i = {}, 0
    for pos, ch in enumerate(s):
        if ch == OBJ:
            ranges["{%d, 1}" % pos] = out(*refs[i]); i += 1
    v = {"string": s}
    if ranges:
        v["attachmentsByRange"] = ranges
    return {"Value": v, "WFSerializationType": "WFTextTokenString"}

def dictionary(pairs):
    return {"Value": {"WFDictionaryFieldValueItems": [
        {"WFItemType": 0, "WFKey": text(k), "WFValue": v} for k, v in pairs]},
        "WFSerializationType": "WFDictionaryFieldValue"}

def action(ident, params):
    return {"WFWorkflowActionIdentifier": ident, "WFWorkflowActionParameters": params}

shot, ocr, code, parts, addr, pub, key, post, msg = (uid() for _ in range(9))

def item(u, index, name, src):
    return action("is.workflow.actions.getitemfromlist", {
        "UUID": u, "CustomOutputName": name, "WFItemSpecifier": "Item At Index",
        "WFItemIndex": index, "WFInput": attach(*src)})

actions = [
    action("is.workflow.actions.comment", {"WFCommentActionText":
        "Pocket Money: logs the Google Pay receipt on screen. Double-tap the back of your iPhone on a 'Paid to' receipt."}),
    action("is.workflow.actions.text", {"UUID": code, "CustomOutputName": "Setup code", "WFTextActionText": ""}),
    action("is.workflow.actions.text.split", {"UUID": parts, "CustomOutputName": "Setup parts",
        "WFTextSeparator": "Custom", "WFTextCustomSeparator": "|", "text": attach(code, "Setup code")}),
    item(addr, 1, "Database address", (parts, "Setup parts")),
    item(pub, 2, "Public key", (parts, "Setup parts")),
    item(key, 3, "Log key", (parts, "Setup parts")),
    action("is.workflow.actions.takescreenshot", {"UUID": shot}),
    action("is.workflow.actions.extracttextfromimage", {"UUID": ocr,
        "WFImage": attach(shot, "Screenshot")}),
    action("is.workflow.actions.downloadurl", {
        "UUID": post, "CustomOutputName": "Pocket Money reply",
        "WFURL": text(OBJ + "/rest/v1/rpc/log_receipt", [(addr, "Database address")]),
        "WFHTTPMethod": "POST", "ShowHeaders": True,
        "WFHTTPHeaders": dictionary([
            ("apikey", text(OBJ, [(pub, "Public key")])),
            ("Content-Type", text("application/json"))]),
        "WFHTTPBodyType": "JSON",
        "WFJSONValues": dictionary([
            ("token", text(OBJ, [(key, "Log key")])),
            ("receipt", text(OBJ, [(ocr, "Text from Image")])),
            ("source", text("back_tap"))])}),
    action("is.workflow.actions.getvalueforkey", {"UUID": msg, "WFDictionaryKey": "message",
        "WFInput": attach(post, "Pocket Money reply")}),
    action("is.workflow.actions.notification", {"WFNotificationActionTitle": "Pocket Money",
        "WFNotificationActionBody": text(OBJ, [(msg, "Dictionary Value")]),
        "WFNotificationActionSound": False}),
]

shortcut = {
    "WFWorkflowClientVersion": "2607.0.2",
    "WFWorkflowMinimumClientVersion": 900,
    "WFWorkflowMinimumClientVersionString": "900",
    "WFWorkflowIcon": {"WFWorkflowIconStartColor": 4292093695, "WFWorkflowIconGlyphNumber": 59511},
    "WFWorkflowTypes": [],
    "WFWorkflowInputContentItemClasses": [],
    "WFWorkflowOutputContentItemClasses": [],
    "WFWorkflowHasShortcutInputVariables": False,
    "WFWorkflowImportQuestions": [{
        "ActionIndex": 1, "Category": "Parameter", "ParameterKey": "WFTextActionText", "DefaultValue": "",
        "Text": "Paste your setup code from Pocket Money > Settings > Shortcut and widget > Copy setup code"}],
    "WFWorkflowActions": actions,
}

with open(sys.argv[1] if len(sys.argv) > 1 else "Log payment unsigned.shortcut", "wb") as f:
    plistlib.dump(shortcut, f, fmt=plistlib.FMT_BINARY)
