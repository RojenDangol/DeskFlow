namespace DeskFlow.Domain.Enums;

public enum TicketAuditEventType : byte
{
    Created = 1,
    Assigned = 2,
    StatusChanged = 3,
    CommentAdded = 4,
    InternalNoteAdded = 5,
    CommentDeleted = 6,
    InternalNoteDeleted = 7,
    AttachmentAdded = 8,
    AttachmentDeleted = 9
}
