namespace Redmine {
  interface Issue {
    id: number;
    project: {
      id: number;
      name: string;
    };
    tracker: {
      id: number;
      name: string;
    };
    status: {
      id: number;
      name: string;
      is_closed: boolean;
    };
    priority: {
      id: number;
      name: string;
    };
    author: {
      id: number;
      name: string;
    };
    assigned_to: {
      id: number;
      name: string;
    };
    parent?: {
      id: number;
    };
    subject: string;
    description: string;
    done_ratio: number;
    is_private: boolean;
    created_on: string;
    updated_on: string;
    start_date: string;
    due_date: string;
    spent_hours: number;
    total_spent_hours: number;
    custom_fields: unknown[];
    attachments?: Attachment[];
  }

  interface FullIssue extends Issue {
    custom_fields: CustomField[];
  }

  interface CustomField {
    id: number;
    name: string;
    value: any;
    multiple?: boolean;
  }

  export interface Attachment {
    id: number;
    filename: string;
    filesize: number;
    content_type: string;
    description: string;
    content_url: string;
    author: Author;
    created_on: string;
  }

  interface Author {
    id: number;
    name: string;
  }
}
