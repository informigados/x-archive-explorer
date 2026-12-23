from flask import current_app
from flask_wtf import FlaskForm
from flask_wtf.file import FileField, FileRequired
from wtforms import BooleanField, IntegerField, PasswordField, SelectField, StringField, SubmitField, TextAreaField
from wtforms.i18n import get_translations
from wtforms.validators import DataRequired, Email, EqualTo, InputRequired, Length, NumberRange, Optional, ValidationError

from app.services.i18n import get_current_language, t


class LocalizedForm(FlaskForm):
    class Meta(FlaskForm.Meta):
        def get_translations(self, form):
            locale = "pt_BR" if get_current_language() == "pt-BR" else "en"
            return get_translations((locale,))

        def bind_field(self, form, unbound_field, options):
            field = super().bind_field(form, unbound_field, options)
            if unbound_field.args:
                field.label.text = t(field.label.text)
            return field


class ImportModeForm(LocalizedForm):
    import_mode = SelectField(
        "archive.import.mode", default="merge", validators=[DataRequired()]
    )

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self.import_mode.choices = [
            ("merge", t("archive.mode.merge")),
            ("overwrite", t("archive.mode.overwrite")),
        ]


def validate_archive_extension(_form, field):
    _, _, extension = field.data.filename.rpartition(".")
    if extension.lower() not in current_app.config["ALLOWED_EXTENSIONS"]:
        raise ValidationError(t("flash.invalid_extension"))


class LoginForm(LocalizedForm):
    email = StringField("login.email", validators=[DataRequired(), Length(max=255)])
    password = PasswordField("login.password", validators=[DataRequired(), Length(min=8)])
    submit = SubmitField("login.title")


class ArchiveCreateForm(LocalizedForm):
    name = StringField("archive.create.name", validators=[DataRequired(), Length(max=255)])
    description = TextAreaField("archive.create.description")
    submit = SubmitField("archive.create.title")


class ArchiveUploadForm(ImportModeForm):
    archive_file = FileField(
        "archive.import.file",
        validators=[FileRequired(), validate_archive_extension],
    )
    submit = SubmitField("archive.import.submit")


class ApiSyncForm(ImportModeForm):
    username = StringField("archive.api_sync.username", validators=[Optional(), Length(max=50)])
    user_id = StringField("archive.api_sync.user_id", validators=[Optional(), Length(max=100)])
    import_mode = SelectField(
        "archive.api_sync.mode", default="merge", validators=[DataRequired()]
    )
    include_replies = BooleanField("archive.api_sync.include_replies", default=True)
    incremental_sync = BooleanField("archive.api_sync.incremental", default=True)
    include_conversation_replies = BooleanField("archive.api_sync.include_conversation_replies", default=False)
    max_pages = IntegerField("archive.api_sync.max_pages", validators=[DataRequired(), NumberRange(min=1, max=50)], default=3)
    max_results = IntegerField(
        "archive.api_sync.max_results",
        validators=[DataRequired(), NumberRange(min=5, max=100)],
        default=100,
    )
    conversation_max_pages = IntegerField(
        "archive.api_sync.conversation_pages",
        validators=[DataRequired(), NumberRange(min=1, max=20)],
        default=3,
    )
    conversation_reply_window_days = IntegerField(
        "archive.api_sync.conversation_window_days",
        validators=[InputRequired(), NumberRange(min=0, max=7)],
        default=7,
    )
    submit = SubmitField("archive.api_sync.submit")

    def validate(self, extra_validators=None):
        if not super().validate(extra_validators=extra_validators):
            return False
        if not (self.username.data or self.user_id.data):
            self.username.errors.append(t("archive.api_sync.identity_required"))
            return False
        return True


class UserCreateForm(LocalizedForm):
    username = StringField("users.username", validators=[DataRequired(), Length(min=3, max=120)])
    email = StringField("users.email", validators=[DataRequired(), Email(), Length(max=255)])
    role = SelectField(
        "users.role",
        choices=[("viewer", "Viewer"), ("admin", "Administrator")],
        validators=[DataRequired()],
        default="viewer",
    )
    password = PasswordField("users.password", validators=[DataRequired(), Length(min=8, max=128)])
    submit = SubmitField("users.create_submit")


class UserEditForm(LocalizedForm):
    username = StringField("users.username", validators=[DataRequired(), Length(min=3, max=120)])
    email = StringField("users.email", validators=[DataRequired(), Email(), Length(max=255)])
    role = SelectField(
        "users.role",
        choices=[("viewer", "Viewer"), ("admin", "Administrator")],
        validators=[DataRequired()],
        default="viewer",
    )
    submit = SubmitField("users.save_submit")


class UserPasswordForm(LocalizedForm):
    password = PasswordField("users.password", validators=[DataRequired(), Length(min=8, max=128)])
    password_confirm = PasswordField(
        "users.password_confirm",
        validators=[DataRequired(), EqualTo("password")],
    )
    submit = SubmitField("users.password_submit")
